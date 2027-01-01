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
    /// Where the points are, and by what a line from one to the next leaves the one and comes to the other
    private var at: [SIMD2<Float>] = [], across: [(SIMD2<Float>, SIMD2<Float>)] = [], down: [(SIMD2<Float>, SIMD2<Float>)] = []
    private var ink: [SIMD4<Float>] = [], inkAcross: [(SIMD4<Float>, SIMD4<Float>)] = [], inkDown: [(SIMD4<Float>, SIMD4<Float>)] = []
    /// None of points or colours that are too few
    init?(_ m: MeshGradient, _ colors: [Color.Resolved]) {
        (w, h, smooth, even, self.colors) = (m.width, m.height, m.smoothsColors, m.colorSpace == .perceptual, colors)
        guard w > 1, h > 1, colors.count == w * h else { return nil }
        switch m.locations {
        case .points(let p):
            guard p.count == w * h else { return nil }
            at = p
            (across, down) = (bends(p, 1), bends(p, w))
        case .bezierPoints(let p):
            guard p.count == w * h else { return nil }
            at = p.map(\.position)
            across = p.indices.map { i in i % w == w - 1 ? (.zero, .zero) : (3 * (p[i].trailingControlPoint - p[i].position), 3 * (p[i + 1].position - p[i + 1].leadingControlPoint)) }
            down = p.indices.map { i in i >= w * (h - 1) ? (.zero, .zero) : (3 * (p[i].bottomControlPoint - p[i].position), 3 * (p[i + w].position - p[i + w].topControlPoint)) }
        }
        // Clear ones have no say in the colour.
        ink = colors.map { c in let v = even ? c.lms : (c.red, c.green, c.blue); return SIMD4(v.0 * c.opacity, v.1 * c.opacity, v.2 * c.opacity, c.opacity) }
        if smooth { (inkAcross, inkDown) = (calm(ink, 1), calm(ink, w)) }
    }
    /// A line goes through a point half way between where it comes from and where it goes on to, and as fast as it is far to the next one on that side;
    /// from the ends it goes straight (read off Apple's pictures).
    private func bends(_ p: [SIMD2<Float>], _ step: Int) -> [(SIMD2<Float>, SIMD2<Float>)] {
        func long(_ v: SIMD2<Float>) -> Float { (v.x * v.x + v.y * v.y).squareRoot() }
        func unit(_ v: SIMD2<Float>) -> SIMD2<Float> { let l = long(v); return l > 0 ? v / l : .zero }
        func way(_ i: Int) -> SIMD2<Float>? {
            let n = step == 1 ? i % w : i / w, last = (step == 1 ? w : h) - 1
            return n == 0 || n == last ? nil : unit(unit(p[i] - p[i - step]) + unit(p[i + step] - p[i]))
        }
        return p.indices.map { i in
            guard (step == 1 ? i % w < w - 1 : i < w * (h - 1)) else { return (.zero, .zero) }
            let c = p[i + step] - p[i], l = long(c)
            return (way(i).map { $0 * l } ?? c, way(i + step).map { $0 * l } ?? c)
        }
    }
    /// The same of colours, as Apple's has them (read off its pictures): each of their numbers stands still at the ends and where it turns round, and
    /// nowhere goes more than three times as fast as from one point to the next, so that it never goes past a point.
    private func calm(_ p: [SIMD4<Float>], _ step: Int) -> [(SIMD4<Float>, SIMD4<Float>)] {
        let all: [SIMD4<Float>] = p.indices.map { i in
            let n = step == 1 ? i % w : i / w, last = (step == 1 ? w : h) - 1
            guard n > 0, n < last else { return .zero }
            let a = p[i] - p[i - step], b = p[i + step] - p[i]
            var m = (a + b) / 2
            for k in 0..<4 { m[k] = a[k] * b[k] <= 0 ? 0 : (a[k] < 0 ? -1 : 1) * min(abs(m[k]), 3 * abs(a[k]), 3 * abs(b[k])) }
            return m
        }
        return p.indices.map { ($0 + step < p.count) ? (all[$0], all[$0 + step]) : (.zero, .zero) }
    }
    /// What the four numbers of a side count for at a part of it: the first end and how fast it leaves it, the last and how fast it comes there
    private func curve(_ t: Float) -> SIMD4<Float> { let s = t * t, c = s * t; return SIMD4(2 * c - 3 * s + 1, c - 2 * s + t, 3 * s - 2 * c, c - s) }
    /// A Coons patch: what is between its upper and lower side, and what is between the two others, less what is between its corners. (That it is one
    /// was read off Apple's picture of two by two colours.)
    private func patch<V: SIMD>(_ p: [V], _ a: [(V, V)], _ d: [(V, V)], _ i: Int, _ u: Float, _ v: Float, _ cu: SIMD4<Float>, _ cv: SIMD4<Float>) -> V where V.Scalar == Float {
        func side(_ k: Int, _ l: Int, _ m: [(V, V)], _ c: SIMD4<Float>) -> V { let x = p[k] * c.x + p[l] * c.z; return x + m[k].0 * c.y + m[k].1 * c.w }
        let top = side(i, i + 1, a, cu), low = side(i + w, i + w + 1, a, cu), left = side(i, i + w, d, cv), right = side(i + 1, i + w + 1, d, cv)
        let across = top * (1 - v) + low * v, down = left * (1 - u) + right * u
        let upper = p[i] * (1 - u) + p[i + 1] * u, lower = p[i + w] * (1 - u) + p[i + w + 1] * u
        return across + down - (upper * (1 - v) + lower * v)
    }
    private func seen(_ c: SIMD4<Float>) -> SIMD4<Float> {
        guard even, c.w > 0 else { return c }
        let r = Color.Resolved(lms: (c.x / c.w, c.y / c.w, c.z / c.w), c.w)
        return SIMD4(r.red * c.w, r.green * c.w, r.blue * c.w, c.w)
    }
    /// Whether the four sides of a patch go straight from point to point: it is two triangles then, as Apple's is.
    private func isFlat(_ k: Int) -> Bool { [(across[k], k + 1, k), (across[k + w], k + w + 1, k + w), (down[k], k + w, k), (down[k + 1], k + w + 1, k + 1)].allSatisfy { m, to, from in let c = at[to] - at[from], d = (m.0 - c, m.1 - c); return max(abs(d.0.x), abs(d.0.y), abs(d.1.x), abs(d.1.y)) < 0.0005 } }
    /// The colours of a patch, in steps that are fine enough to go straight between them
    private func inks(_ i: Int, _ m: Int) -> [SIMD4<Float>] {
        let steps = (0...m).map { curve(Float($0) / Float(m)) }
        var all: [SIMD4<Float>] = []
        all.reserveCapacity((m + 1) * (m + 1))
        for y in 0...m { for x in 0...m {
            let fx = Float(x) / Float(m), fy = Float(y) / Float(m)
            if smooth { all.append(seen(patch(ink, inkAcross, inkDown, i, fx, fy, steps[x], steps[y]))) } else {
                let top = ink[i] * (1 - fx) + ink[i + 1] * fx, low = ink[i + w] * (1 - fx) + ink[i + w + 1] * fx
                all.append(seen(top * (1 - fy) + low * fy))
            }
        } }
        return all
    }
    func picture(_ pw: Int, _ ph: Int, _ under: Color.Resolved, _ size: CGSize) -> CGImage? {
        var out = [UInt8](repeating: 0, count: pw * ph * 4)
        func byte(_ v: Float) -> UInt8 { UInt8(max(0, min(255, (v * 255).rounded()))) }
        let b = SIMD4(under.red * under.opacity, under.green * under.opacity, under.blue * under.opacity, under.opacity)
        if b.w > 0 { for i in stride(from: 0, to: out.count, by: 4) { (out[i], out[i + 1], out[i + 2], out[i + 3]) = (byte(b.x), byte(b.y), byte(b.z), byte(b.w)) } }
        let full = SIMD2(Float(size.width), Float(size.height))
        out.withUnsafeMutableBufferPointer { px in
            for j in 0..<h - 1 { for i in 0..<w - 1 {
                let k = j * w + i, n = isFlat(k) ? 1 : 16, m = max(4, min(48, max(pw / w, ph / h) / 5)), steps = (0...n).map { curve(Float($0) / Float(n)) }
                let table = inks(k, m), fine = Float(m)
                var spots: [SIMD2<Float>] = []
                for y in 0...n { for x in 0...n { spots.append(patch(at, across, down, k, Float(x) / Float(n), Float(y) / Float(n), steps[x], steps[y]) * full) } }
                table.withUnsafeBufferPointer { table in
                    func lay(_ a: (Int, Int), _ b2: (Int, Int), _ c: (Int, Int)) {
                        let p = spots[a.1 * (n + 1) + a.0], q = spots[b2.1 * (n + 1) + b2.0], r = spots[c.1 * (n + 1) + c.0], area = (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x)
                        guard abs(area) > 1e-6 else { return }
                        let y0 = max(0, Int((min(p.y, q.y, r.y) - 0.5).rounded(.up))), y1 = min(ph - 1, Int((max(p.y, q.y, r.y) - 0.5).rounded(.down)))
                        let x0 = max(0, Int((min(p.x, q.x, r.x) - 0.5).rounded(.up))), x1 = min(pw - 1, Int((max(p.x, q.x, r.x) - 0.5).rounded(.down)))
                        guard y0 <= y1, x0 <= x1 else { return }
                        let k = 1 / area, s = fine / Float(n), (ax, ay, bx, by, cx, cy) = (Float(a.0) * s, Float(a.1) * s, Float(b2.0) * s, Float(b2.1) * s, Float(c.0) * s, Float(c.1) * s)
                        for y in y0...y1 {
                            let fy = Float(y) + 0.5
                            for x in x0...x1 {
                                let fx = Float(x) + 0.5, v = ((fx - p.x) * (r.y - p.y) - (fy - p.y) * (r.x - p.x)) * k, t = ((q.x - p.x) * (fy - p.y) - (q.y - p.y) * (fx - p.x)) * k
                                guard v >= -0.0005, t >= -0.0005, v + t <= 1.0005 else { continue }
                                // Where it is in the patch, and the colour of that
                                let o = 1 - v - t, gx = max(0, min(fine, ax * o + bx * v + cx * t)), gy = max(0, min(fine, ay * o + by * v + cy * t)), ix = min(m - 1, Int(gx)), iy = min(m - 1, Int(gy)), e = iy * (m + 1) + ix
                                let hx = gx - Float(ix), hy = gy - Float(iy), top = table[e] * (1 - hx) + table[e + 1] * hx, low = table[e + m + 1] * (1 - hx) + table[e + m + 2] * hx
                                var c = top * (1 - hy) + low * hy
                                let i = (y * pw + x) * 4
                                if c.w < 0.999, b.w > 0 { c += b * (1 - c.w) }
                                (px[i], px[i + 1], px[i + 2], px[i + 3]) = (byte(c.x), byte(c.y), byte(c.z), byte(c.w))
                            }
                        }
                    }
                    for y in 0..<n { for x in 0..<n { lay((x, y), (x + 1, y), (x + 1, y + 1)); lay((x, y), (x + 1, y + 1), (x, y + 1)) } }
                }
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
