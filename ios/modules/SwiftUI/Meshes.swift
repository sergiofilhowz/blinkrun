import CoreGraphics

// A gradient that is as far stretched as what it fills, one between the points of a net, and gradients that go from colour to colour another way.

// MARK: As wide and as high as its room

public nonisolated struct EllipticalGradient: Basic, ShapeStyle, Sendable {
    let gradient: Gradient, center: UnitPoint, from: CGFloat, to: CGFloat
    init(any g: Gradient, _ c: UnitPoint, _ a: CGFloat, _ b: CGFloat) { (gradient, center, from, to) = (g, c, a, b) }
    public init(gradient: Gradient, center: UnitPoint = .center, startRadiusFraction a: CGFloat = 0, endRadiusFraction b: CGFloat = 0.5) { self.init(any: gradient, center, a, b) }
    public init(colors: [Color], center: UnitPoint = .center, startRadiusFraction a: CGFloat = 0, endRadiusFraction b: CGFloat = 0.5) { self.init(gradient: Gradient(colors: colors), center: center, startRadiusFraction: a, endRadiusFraction: b) }
    public init(stops: [Gradient.Stop], center: UnitPoint = .center, startRadiusFraction a: CGFloat = 0, endRadiusFraction b: CGFloat = 0.5) { self.init(gradient: Gradient(stops: stops), center: center, startRadiusFraction: a, endRadiusFraction: b) }
    func ink(_ r: CGRect, _ e: EnvironmentValues) -> Ink {
        let c = r.at(center, e)
        return .radial(e.stops(gradient), .zero, from, .zero, to, CGAffineTransform(a: max(r.width, 0.001), b: 0, c: 0, d: max(r.height, 0.001), tx: c.x, ty: c.y))
    }
}
extension ShapeStyle where Self == EllipticalGradient {
    public static func ellipticalGradient(_ g: Gradient, center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) -> Self { Self(gradient: g, center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
    public static func ellipticalGradient(_ g: AnyGradient, center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) -> Self { Self(any: g.own, center, startRadiusFraction, endRadiusFraction) }
    public static func ellipticalGradient(colors: [Color], center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) -> Self { Self(colors: colors, center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
    public static func ellipticalGradient(stops: [Gradient.Stop], center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) -> Self { Self(stops: stops, center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
}
extension EllipticalGradient: Painted { func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) { pen.fill(.rect(pen.snap(r)), in: pen.snap(r), e.dye(self), e) } }
extension EllipticalGradient: Leaf { func box(_ n: Node) -> Box { Filling(n) } }

// MARK: A net of points

public nonisolated struct MeshGradient: Basic, ShapeStyle, Equatable, Sendable {
    /// A point of the net and what the four lines from it aim at
    public struct BezierPoint: Hashable, Sendable {
        public var position: SIMD2<Float>, leadingControlPoint: SIMD2<Float>, topControlPoint: SIMD2<Float>, trailingControlPoint: SIMD2<Float>, bottomControlPoint: SIMD2<Float>
        public init(position: SIMD2<Float>, leadingControlPoint: SIMD2<Float>, topControlPoint: SIMD2<Float>, trailingControlPoint: SIMD2<Float>, bottomControlPoint: SIMD2<Float>) {
            (self.position, self.leadingControlPoint, self.topControlPoint, self.trailingControlPoint, self.bottomControlPoint) = (position, leadingControlPoint, topControlPoint, trailingControlPoint, bottomControlPoint)
        }
    }
    public enum Locations: Hashable, Sendable { case points([SIMD2<Float>]), bezierPoints([BezierPoint]) }
    public enum Colors: Hashable, Sendable { case colors([Color]), resolvedColors([Color.Resolved]) }
    public var width: Int, height: Int, locations: Locations, colors: Colors, background: Color, smoothsColors: Bool, colorSpace: Gradient.ColorSpace
    public init(width: Int, height: Int, locations: Locations, colors: Colors, background: Color = .clear, smoothsColors: Bool = true, colorSpace: Gradient.ColorSpace = .device) {
        (self.width, self.height, self.locations, self.colors, self.background, self.smoothsColors, self.colorSpace) = (width, height, locations, colors, background, smoothsColors, colorSpace)
    }
    public init(width: Int, height: Int, points: [SIMD2<Float>], colors: [Color], background: Color = .clear, smoothsColors: Bool = true, colorSpace: Gradient.ColorSpace = .device) {
        self.init(width: width, height: height, locations: .points(points), colors: .colors(colors), background: background, smoothsColors: smoothsColors, colorSpace: colorSpace)
    }
    public init(width: Int, height: Int, points: [SIMD2<Float>], resolvedColors: [Color.Resolved], background: Color = .clear, smoothsColors: Bool = true, colorSpace: Gradient.ColorSpace = .device) {
        self.init(width: width, height: height, locations: .points(points), colors: .resolvedColors(resolvedColors), background: background, smoothsColors: smoothsColors, colorSpace: colorSpace)
    }
    public init(width: Int, height: Int, bezierPoints: [BezierPoint], colors: [Color], background: Color = .clear, smoothsColors: Bool = true, colorSpace: Gradient.ColorSpace = .device) {
        self.init(width: width, height: height, locations: .bezierPoints(bezierPoints), colors: .colors(colors), background: background, smoothsColors: smoothsColors, colorSpace: colorSpace)
    }
    public init(width: Int, height: Int, bezierPoints: [BezierPoint], resolvedColors: [Color.Resolved], background: Color = .clear, smoothsColors: Bool = true, colorSpace: Gradient.ColorSpace = .device) {
        self.init(width: width, height: height, locations: .bezierPoints(bezierPoints), colors: .resolvedColors(resolvedColors), background: background, smoothsColors: smoothsColors, colorSpace: colorSpace)
    }

    func resolved(_ e: EnvironmentValues) -> [Color.Resolved] { switch colors { case .colors(let all): all.map { $0.resolve(in: e) }; case .resolvedColors(let all): all } }
    func ink(_ r: CGRect, _ e: EnvironmentValues) -> Ink {
        let under = background.resolve(in: e)
        guard r.width > 0, r.height > 0, let net = Net(self, resolved(e)) else { return .color(under.cgColor) }
        // What is large is drawn a dot for each point: nothing in it is so sharp that more could be seen.
        let k = r.width * r.height * e.displayScale * e.displayScale < 300_000 ? e.displayScale : 1
        let w = max(1, Int((r.width * k).rounded(.up))), h = max(1, Int((r.height * k).rounded(.up)))
        let picture = Net.Kept.one(Net.Kept.Key(of: self, colors: net.colors, under: under, width: w, height: h)) { net.picture(w, h, under, CGSize(width: r.width * k, height: r.height * k)) }
        return picture.map { .tiles($0, CGAffineTransform(a: 1 / k, b: 0, c: 0, d: 1 / k, tx: r.minX, ty: r.minY)) } ?? .color(under.cgColor)
    }
}
extension MeshGradient: Painted { func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) { pen.fill(.rect(pen.snap(r)), in: pen.snap(r), pen.dye(self, e), e) } }
extension MeshGradient: Leaf { func box(_ n: Node) -> Box { Filling(n) } }

/// Patches between four points each: where a part of one lies and what colour it has goes by cubic curves from point to point.
struct Net {
    let w: Int, h: Int, smooth: Bool, even: Bool, colors: [Color.Resolved]
    private var at: [SIMD2<Float>] = [], across: [SIMD2<Float>] = [], down: [SIMD2<Float>] = []
    private var ink: [SIMD4<Float>] = [], inkAcross: [SIMD4<Float>] = [], inkDown: [SIMD4<Float>] = []
    /// None of points or colours that are too few
    init?(_ m: MeshGradient, _ colors: [Color.Resolved]) {
        (w, h, smooth, even, self.colors) = (m.width, m.height, m.smoothsColors, m.colorSpace == .perceptual, colors)
        guard w > 1, h > 1, colors.count == w * h else { return nil }
        switch m.locations {
        case .points(let p):
            guard p.count == w * h else { return nil }
            at = p
            (across, down) = (slopes(p, 1), slopes(p, w))
        case .bezierPoints(let p):
            guard p.count == w * h else { return nil }
            at = p.map(\.position)
            across = p.enumerated().map { i, b in let a = b.position - b.leadingControlPoint, c = b.trailingControlPoint - b.position; return 3 * (i % w == 0 ? c : i % w == w - 1 ? a : (a + c) / 2) }
            down = p.enumerated().map { i, b in let a = b.position - b.topControlPoint, c = b.bottomControlPoint - b.position; return 3 * (i < w ? c : i >= w * (h - 1) ? a : (a + c) / 2) }
        }
        // Clear ones have no say in the colour.
        ink = colors.map { c in let v = even ? c.lms : (c.red, c.green, c.blue); return SIMD4(v.0 * c.opacity, v.1 * c.opacity, v.2 * c.opacity, c.opacity) }
        if smooth { (inkAcross, inkDown) = (slopes(ink, 1), slopes(ink, w)) }
    }
    /// How fast it goes at each point, by those on both sides of it
    private func slopes<V: SIMD>(_ p: [V], _ step: Int) -> [V] where V.Scalar == Float {
        p.indices.map { i in
            let n = step == 1 ? i % w : i / w, last = (step == 1 ? w : h) - 1
            return n == 0 ? p[i + step] - p[i] : n == last ? p[i] - p[i - step] : (p[i + step] - p[i - step]) / 2
        }
    }
    private func curve(_ t: Float) -> SIMD4<Float> { let s = t * t, c = s * t; return SIMD4(2 * c - 3 * s + 1, c - 2 * s + t, 3 * s - 2 * c, c - s) }
    private func patch<V: SIMD>(_ p: [V], _ a: [V], _ d: [V], _ i: Int, _ u: SIMD4<Float>, _ v: SIMD4<Float>) -> V where V.Scalar == Float {
        func row(_ k: Int) -> V { let x = p[k] * u.x + p[k + 1] * u.z; return x + a[k] * u.y + a[k + 1] * u.w }
        func side(_ k: Int) -> V { d[k] * u.x + d[k + 1] * u.z }
        let x = row(i) * v.x + row(i + w) * v.z
        return x + side(i) * v.y + side(i + w) * v.w
    }
    private func seen(_ c: SIMD4<Float>) -> SIMD4<Float> {
        guard even, c.w > 0 else { return c }
        let r = Color.Resolved(lms: (c.x / c.w, c.y / c.w, c.z / c.w), c.w)
        return SIMD4(r.red * c.w, r.green * c.w, r.blue * c.w, c.w)
    }
    func picture(_ pw: Int, _ ph: Int, _ under: Color.Resolved, _ size: CGSize) -> CGImage? {
        var out = [UInt8](repeating: 0, count: pw * ph * 4)
        func byte(_ v: Float) -> UInt8 { UInt8(max(0, min(255, (v * 255).rounded()))) }
        let b = SIMD4(under.red * under.opacity, under.green * under.opacity, under.blue * under.opacity, under.opacity)
        if b.w > 0 { for i in stride(from: 0, to: out.count, by: 4) { (out[i], out[i + 1], out[i + 2], out[i + 3]) = (byte(b.x), byte(b.y), byte(b.z), byte(b.w)) } }
        let n = 16, full = SIMD2(Float(size.width), Float(size.height)), steps = (0...n).map { curve(Float($0) / Float(n)) }
        var spots = [SIMD2<Float>](repeating: .zero, count: (n + 1) * (n + 1)), inks = [SIMD4<Float>](repeating: .zero, count: (n + 1) * (n + 1))
        out.withUnsafeMutableBufferPointer { px in
            func lay(_ a: Int, _ b2: Int, _ c: Int) {
                let p = spots[a], q = spots[b2], r = spots[c], area = (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x)
                guard abs(area) > 1e-6 else { return }
                let y0 = max(0, Int((min(p.y, q.y, r.y) - 0.5).rounded(.up))), y1 = min(ph - 1, Int((max(p.y, q.y, r.y) - 0.5).rounded(.down)))
                let x0 = max(0, Int((min(p.x, q.x, r.x) - 0.5).rounded(.up))), x1 = min(pw - 1, Int((max(p.x, q.x, r.x) - 0.5).rounded(.down)))
                guard y0 <= y1, x0 <= x1 else { return }
                let (ca, cb, cc) = (inks[a], inks[b2], inks[c]), k = 1 / area
                for y in y0...y1 {
                    let fy = Float(y) + 0.5
                    for x in x0...x1 {
                        let fx = Float(x) + 0.5, v = ((fx - p.x) * (r.y - p.y) - (fy - p.y) * (r.x - p.x)) * k, t = ((q.x - p.x) * (fy - p.y) - (q.y - p.y) * (fx - p.x)) * k
                        guard v >= -0.0005, t >= -0.0005, v + t <= 1.0005 else { continue }
                        let half = ca * (1 - v - t) + cb * v
                        var c = half + cc * t
                        let i = (y * pw + x) * 4
                        if c.w < 0.999, b.w > 0 { c += b * (1 - c.w) }
                        (px[i], px[i + 1], px[i + 2], px[i + 3]) = (byte(c.x), byte(c.y), byte(c.z), byte(c.w))
                    }
                }
            }
            for j in 0..<h - 1 { for i in 0..<w - 1 {
                let k = j * w + i
                for y in 0...n { for x in 0...n {
                    let (u, v) = (steps[x], steps[y]), s = y * (n + 1) + x
                    spots[s] = patch(at, across, down, k, u, v) * full
                    if smooth { inks[s] = seen(patch(ink, inkAcross, inkDown, k, u, v)) } else {
                        let fx = Float(x) / Float(n), fy = Float(y) / Float(n), top = ink[k] * (1 - fx) + ink[k + 1] * fx, low = ink[k + w] * (1 - fx) + ink[k + w + 1] * fx
                        inks[s] = seen(top * (1 - fy) + low * fy)
                    }
                } }
                for y in 0..<n { for x in 0..<n { let s = y * (n + 1) + x; lay(s, s + 1, s + n + 1); lay(s + 1, s + n + 2, s + n + 1) } }
            } }
        }
        guard let data = CGDataProvider(data: Data(out) as CFData), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGImage(width: pw, height: ph, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: pw * 4, space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: data, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
    /// The last few pictures, as most nets are drawn again as they were
    enum Kept {
        struct Key: Equatable { let of: MeshGradient, colors: [Color.Resolved], under: Color.Resolved, width: Int, height: Int }
        nonisolated(unsafe) private static var all: [(Key, CGImage)] = []
        static func one(_ k: Key, _ make: () -> CGImage?) -> CGImage? {
            if let i = all.firstIndex(where: { $0.0 == k }) { let one = all.remove(at: i); all.append(one); return one.1 }
            guard let made = make() else { return nil }
            all.append((k, made))
            if all.count > 6 { all.removeFirst() }
            return made
        }
    }
}
/// A net whose points and colours go to others.
final class MovesNet: Moves {
    typealias Spot = AnimatablePair<Float, Float>
    private var spots: [Flow<Spot>], inks: [Flow<Color.Resolved.AnimatableData>], of: MeshGradient
    private static func flat(_ m: MeshGradient) -> [Spot] {
        func pair(_ p: SIMD2<Float>) -> Spot { Spot(p.x, p.y) }
        switch m.locations {
        case .points(let p): return p.map(pair)
        case .bezierPoints(let p): return p.flatMap { [pair($0.position), pair($0.leadingControlPoint), pair($0.topControlPoint), pair($0.trailingControlPoint), pair($0.bottomControlPoint)] }
        }
    }
    init(_ m: MeshGradient, _ e: EnvironmentValues) { (of, spots, inks) = (m, Self.flat(m).map { Flow($0) }, m.resolved(e).map { Flow($0.animatableData) }) }
    override var isMoving: Bool { spots.contains { $0.isMoving } || inks.contains { $0.isMoving } }
    override func now() -> Any {
        var m = of, p: [SIMD2<Float>] = [], c: [Color.Resolved] = []
        for i in spots.indices { let s = spots[i].now(); p.append(SIMD2(s.first, s.second)) }
        for i in inks.indices { c.append(Color.Resolved(way: inks[i].now())) }
        m.colors = .resolvedColors(c)
        if case .points = of.locations { m.locations = .points(p) } else {
            m.locations = .bezierPoints(stride(from: 0, to: p.count, by: 5).map { MeshGradient.BezierPoint(position: p[$0], leadingControlPoint: p[$0 + 1], topControlPoint: p[$0 + 2], trailingControlPoint: p[$0 + 3], bottomControlPoint: p[$0 + 4]) })
        }
        return m
    }
    override func go(to new: Any, _ e: EnvironmentValues, _ a: Animation?) -> Bool {
        guard let m = Self.net(new) else { return false }
        let s = Self.flat(m), c = m.resolved(e)
        guard m.width == of.width, m.height == of.height, s.count == spots.count, c.count == inks.count else { return false }
        of = m
        for i in s.indices { spots[i].go(to: s[i], a) }
        for i in c.indices { inks[i].go(to: c[i].animatableData, a) }
        return true
    }
    static func net(_ s: Any) -> MeshGradient? { (s as? AnyShapeStyle).map { net($0.own) } ?? s as? MeshGradient }
}

// MARK: From colour to colour another way

extension Gradient { public func colorSpace(_ s: ColorSpace) -> AnyGradient { var g = self; g.space = s; return AnyGradient(g) } }
extension AnyGradient { public func colorSpace(_ s: Gradient.ColorSpace) -> AnyGradient { own.colorSpace(s) } }
