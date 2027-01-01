import Foundation

// What areas are filled with when one colour isn't enough: shadings that a function counts, nets of colours, and patterns that somebody draws.

public struct CGFunctionCallbacks {
    public var version: UInt32, evaluate: CGFunctionEvaluateCallback?, releaseInfo: CGFunctionReleaseInfoCallback?
    public init(version: UInt32, evaluate: CGFunctionEvaluateCallback?, releaseInfo: CGFunctionReleaseInfoCallback?) { (self.version, self.evaluate, self.releaseInfo) = (version, evaluate, releaseInfo) }
}
public typealias CGFunctionEvaluateCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CGFloat>, UnsafeMutablePointer<CGFloat>) -> Void
public typealias CGFunctionReleaseInfoCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void
public final class CGFunction: @unchecked Sendable {
    private let info: UnsafeMutableRawPointer?, calls: CGFunctionCallbacks, ins: Int, outs: Int, range: [CGFloat]
    let domain: [CGFloat]
    public init?(info: UnsafeMutableRawPointer?, domainDimension: Int, domain: UnsafePointer<CGFloat>?, rangeDimension: Int, range: UnsafePointer<CGFloat>?, callbacks: UnsafePointer<CGFunctionCallbacks>) {
        guard domainDimension > 0, rangeDimension > 0, callbacks.pointee.evaluate != nil else { return nil }
        (self.info, calls, ins, outs) = (info, callbacks.pointee, domainDimension, rangeDimension)
        self.domain = domain.map { Array(UnsafeBufferPointer(start: $0, count: 2 * domainDimension)) } ?? []
        self.range = range.map { Array(UnsafeBufferPointer(start: $0, count: 2 * rangeDimension)) } ?? []
    }
    deinit { calls.releaseInfo?(info) }
    func of(_ x: [CGFloat]) -> [CGFloat] {
        var out = [CGFloat](repeating: 0, count: outs), x = x
        for i in 0..<min(x.count, domain.count / 2) { x[i] = max(domain[2 * i], min(domain[2 * i + 1], x[i])) }
        calls.evaluate!(info, x, &out)
        for i in 0..<(range.count / 2) { out[i] = max(range[2 * i], min(range[2 * i + 1], out[i])) }
        return out
    }
}

public final class CGShading: @unchecked Sendable {
    enum Kind {
        case axial(CGPoint, CGPoint), radial(CGPoint, CGFloat, CGPoint, CGFloat)
        /// A colour for each place of a rectangle
        case places(CGRect, CGAffineTransform)
        case net(Net)
    }
    let kind: Kind, before: Bool, after: Bool, domain: (CGFloat, CGFloat), color: ([CGFloat]) -> CGColor
    /// Where its colours bend, and whether they go straight between those places.
    let bends: [CGFloat], isStraight: Bool
    var background: CGColor?, box: CGRect?
    init(_ k: Kind, before: Bool = false, after: Bool = false, domain: (CGFloat, CGFloat) = (0, 1), bends: [CGFloat] = [], straight: Bool = false, color: @escaping ([CGFloat]) -> CGColor) { (kind, self.before, self.after, self.domain, self.bends, isStraight, self.color) = (k, before, after, domain, bends, straight, color) }
    private convenience init?(_ k: Kind, _ s: CGColorSpace, _ f: CGFunction, _ a: Bool, _ b: Bool) {
        self.init(k, before: a, after: b, domain: f.domain.count > 1 ? (f.domain[0], f.domain[1]) : (0, 1)) { var c = f.of($0); while c.count <= s.numberOfComponents { c.append(1) }; return CGColor(s, c) }
    }
    public convenience init?(axialSpace s: CGColorSpace, start: CGPoint, end: CGPoint, function: CGFunction, extendStart: Bool, extendEnd: Bool) { self.init(.axial(start, end), s, function, extendStart, extendEnd) }
    public convenience init?(radialSpace s: CGColorSpace, start: CGPoint, startRadius: CGFloat, end: CGPoint, endRadius: CGFloat, function: CGFunction, extendStart: Bool, extendEnd: Bool) { self.init(.radial(start, startRadius, end, endRadius), s, function, extendStart, extendEnd) }

    /// The colours along it: as many as it takes to go straight from one to the next.
    private lazy var stops: [Ink.Stop] = {
        let (a, b) = domain, cuts = ([a] + bends.sorted { (a < b) == ($0 < $1) } + [b]), long = b - a
        var out: [Ink.Stop] = []
        func near(_ x: CGColor, _ y: CGColor, _ m: CGColor) -> Bool { let (p, q, r) = (x.rgba, y.rgba, m.rgba); func one(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat) -> Bool { abs((a + b) / 2 - c) < 0.002 }; return one(p.red, q.red, r.red) && one(p.green, q.green, r.green) && one(p.blue, q.blue, r.blue) && one(p.alpha, q.alpha, r.alpha) }
        func go(_ x: CGFloat, _ cx: CGColor, _ y: CGFloat, _ cy: CGColor, _ deep: Int) {
            let m = (x + y) / 2, cm = color([m])
            if deep > 2, deep > 7 || near(cx, cy, cm) { return }
            go(x, cx, m, cm, deep + 1)
            out.append((cm, long == 0 ? 0 : (m - a) / long))
            go(m, cm, y, cy, deep + 1)
        }
        for (x, y) in zip(cuts, cuts.dropFirst()) {
            // Beside a place where it jumps each side has its own colour.
            let e = (y - x) * 1e-6, cx = color([x + e]), cy = color([y - e])
            out.append((cx, long == 0 ? 0 : (x - a) / long))
            if !isStraight { go(x, cx, y, cy, cuts.count > 24 ? 3 : 0) }
            out.append((cy, long == 0 ? 1 : (y - a) / long))
        }
        return out
    }()
    /// It as an ink by itself, if it can be one: `t` goes from its space to that of the shape.
    func ink(_ t: CGAffineTransform) -> Ink? {
        guard background == nil, box == nil else { return nil }
        switch kind {
        case .axial(let a, let b): return a == b ? nil : .linear(stops, a, b, before: before, after: after, t)
        case .radial(let a, let r, let b, let s): return .radial(stops, a, r, b, s, before: before, after: after, t)
        default: return nil
        }
    }
    /// Lays it down in its own space. `seen` is what may be seen of that, and `scale` how many px a unit has there.
    func write(into list: DisplayList, seen: CGRect, scale: CGFloat, blend: CGBlendMode = .normal, opacity: CGFloat = 1, pattern: Bool = false) {
        list.save()
        if let box { list.clip(.rect(box)) }
        if pattern, let background { list.fill(.rect(seen), .color(background), blend: blend, opacity: opacity) }
        switch kind {
        case .axial, .radial:
            let (bg, bx) = (background, box)
            (background, box) = (nil, nil)
            if let i = ink(.identity) { list.fill(.rect(seen), i, blend: blend, opacity: opacity) }
            (background, box) = (bg, bx)
        case .places(let r, let m):
            // Its colours at points that are as close as px, though no more than can be counted at once.
            let w = max(2, min(512, Int((r.width * hypot(m.a, m.b) * scale).rounded(.up)))), h = max(2, min(512, Int((r.height * hypot(m.c, m.d) * scale).rounded(.up))))
            var px = [UInt8](repeating: 0, count: w * h * 4)
            for y in 0..<h { for x in 0..<w { Net.put(color([r.minX + (CGFloat(x) + 0.5) / CGFloat(w) * r.width, r.minY + (CGFloat(y) + 0.5) / CGFloat(h) * r.height]), &px, (y * w + x) * 4) } }
            list.transform(m)
            list.image(CGImage(made: px, w, h), to: r, blend: blend, opacity: opacity)
        case .net(let n):
            let r = n.box.intersection(seen).insetBy(dx: -1 / scale, dy: -1 / scale)
            guard !r.isNull, r.width > 0, r.height > 0 else { break }
            let k = min(scale, 2048 / max(r.width, r.height)), w = max(1, Int((r.width * k).rounded(.up))), h = max(1, Int((r.height * k).rounded(.up)))
            list.image(CGImage(made: n.px(w, h, CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: -r.minX * k, ty: -r.minY * k), color), w, h), to: CGRect(x: r.minX, y: r.minY, width: CGFloat(w) / k, height: CGFloat(h) / k), blend: blend, opacity: opacity)
        }
        list.restore()
    }
}
/// Triangles with a colour at each corner, or what a function makes a colour of.
final class Net: @unchecked Sendable {
    struct Corner { var at: CGPoint, says: [CGFloat] }
    var corners: [Corner] = []
    private(set) lazy var box = CGPath.box(corners.map(\.at))
    static func put(_ c: CGColor, _ px: inout [UInt8], _ i: Int) {
        let (r, g, b, a) = c.rgba
        func to(_ v: CGFloat) -> UInt8 { UInt8(max(0, min(255, (v * a * 255).rounded()))) }
        (px[i], px[i + 1], px[i + 2], px[i + 3]) = (to(r), to(g), to(b), UInt8(max(0, min(255, (a * 255).rounded()))))
    }
    func px(_ w: Int, _ h: Int, _ t: CGAffineTransform, _ color: ([CGFloat]) -> CGColor) -> [UInt8] {
        var px = [UInt8](repeating: 0, count: w * h * 4)
        // With one number for a corner the function counts in between, else the colours go straight.
        let counts = corners.first.map { $0.says.count == 1 } ?? false
        let table: [[UInt8]] = counts ? { let all = corners.map { $0.says[0] }, a = all.min()!, b = all.max()!; low = (a, b); return (0..<512).map { var p = [UInt8](repeating: 0, count: 4); Self.put(color([a + (b - a) * CGFloat($0) / 511]), &p, 0); return p } }() : []
        for i in stride(from: 0, to: corners.count - 2, by: 3) {
            let (a, b, c) = (corners[i], corners[i + 1], corners[i + 2]), p = a.at.applying(t), q = b.at.applying(t), r = c.at.applying(t)
            let whole = (q.x - p.x) * (r.y - p.y) - (r.x - p.x) * (q.y - p.y)
            guard abs(whole) > 1e-9 else { continue }
            func sides(_ x: CGColor) -> (CGFloat, CGFloat, CGFloat, CGFloat) { let v = x.rgba; return (v.red, v.green, v.blue, v.alpha) }
            let (u, v, s) = counts ? ((a.says[0], 0, 0, 0), (b.says[0], 0, 0, 0), (c.says[0], 0, 0, 0)) : (sides(color(a.says)), sides(color(b.says)), sides(color(c.says)))
            for y in max(0, Int(min(p.y, q.y, r.y).rounded(.down)))..<max(max(0, Int(min(p.y, q.y, r.y).rounded(.down))), min(h, Int(max(p.y, q.y, r.y).rounded(.up)) + 1)) {
                for x in max(0, Int(min(p.x, q.x, r.x).rounded(.down)))..<max(max(0, Int(min(p.x, q.x, r.x).rounded(.down))), min(w, Int(max(p.x, q.x, r.x).rounded(.up)) + 1)) {
                    let fx = CGFloat(x) + 0.5, fy = CGFloat(y) + 0.5
                    let k = ((fx - p.x) * (r.y - p.y) - (r.x - p.x) * (fy - p.y)) / whole, l = ((q.x - p.x) * (fy - p.y) - (fx - p.x) * (q.y - p.y)) / whole, m = 1 - k - l
                    guard k >= -1e-6, l >= -1e-6, m >= -1e-6 else { continue }
                    let o = (y * w + x) * 4, one = m * u.0 + k * v.0 + l * s.0
                    if counts { let c = table[max(0, min(511, low.1 == low.0 ? 0 : Int((one - low.0) / (low.1 - low.0) * 511 + 0.5)))]; (px[o], px[o + 1], px[o + 2], px[o + 3]) = (c[0], c[1], c[2], c[3]); continue }
                    func to(_ v: CGFloat) -> UInt8 { UInt8(max(0, min(255, (v * 255).rounded()))) }
                    (px[o], px[o + 1], px[o + 2], px[o + 3]) = (to(one), to(m * u.1 + k * v.1 + l * s.1), to(m * u.2 + k * v.2 + l * s.2), 255)
                }
            }
        }
        return px
    }
    private var low: (CGFloat, CGFloat) = (0, 1)
    func add(_ a: Corner, _ b: Corner, _ c: Corner) { corners += [a, b, c] }
    /// A patch between four curves: sixteen points, row by row, and the colours of its corners around it.
    func add(patch p: [[CGPoint]], _ c: [[CGFloat]]) {
        let n = 10
        func weights(_ t: CGFloat) -> [CGFloat] { let u = 1 - t; return [u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t] }
        var all: [[Corner]] = []
        for i in 0...n {
            let u = CGFloat(i) / CGFloat(n), a = weights(u)
            all.append((0...n).map { j in
                let v = CGFloat(j) / CGFloat(n), b = weights(v)
                var at = CGPoint.zero
                for r in 0..<4 { for s in 0..<4 { let w = a[r] * b[s]; at.x += w * p[r][s].x; at.y += w * p[r][s].y } }
                return Corner(at: at, says: (0..<c[0].count).map { k in (1 - u) * ((1 - v) * c[0][k] + v * c[1][k]) + u * ((1 - v) * c[3][k] + v * c[2][k]) })
            })
        }
        for i in 0..<n { for j in 0..<n { add(all[i][j], all[i][j + 1], all[i + 1][j]); add(all[i][j + 1], all[i + 1][j + 1], all[i + 1][j]) } }
    }
}
extension CGImage {
    /// Px that were counted here: red, green, blue and the opacity that they are multiplied by.
    convenience init(made px: [UInt8], _ w: Int, _ h: Int) { self.init(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: .rgb, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: CGDataProvider(data: Data(px) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)! }
}

@_foreign public enum CGPatternTiling: Int32, Sendable { case noDistortion, constantSpacingMinimalDistortion, constantSpacing }
public typealias CGPatternDrawPatternCallback = @convention(c) (UnsafeMutableRawPointer?, CGContext) -> Void
public typealias CGPatternReleaseInfoCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void
public struct CGPatternCallbacks {
    public var version: UInt32, drawPattern: CGPatternDrawPatternCallback?, releaseInfo: CGPatternReleaseInfoCallback?
    public init(version: UInt32, drawPattern: CGPatternDrawPatternCallback?, releaseInfo: CGPatternReleaseInfoCallback?) { (self.version, self.drawPattern, self.releaseInfo) = (version, drawPattern, releaseInfo) }
}
public final class CGPattern: @unchecked Sendable {
    enum Kind { case cells(CGRect, CGFloat, CGFloat, colored: Bool, (CGContext) -> Void), shading(CGShading), picture(CGImage) }
    let kind: Kind, matrix: CGAffineTransform
    /// Whether the matrix leads to the device and not to the space that the context began with.
    let isWhole: Bool
    private var release: (() -> Void)?
    /// A picture over and over, and the way from its px to the space of what it fills, where y goes down.
    @_spi(Modules) public convenience init(_ i: CGImage, _ t: CGAffineTransform) { self.init(.picture(i), t) }
    var picture: (CGImage, CGAffineTransform)? { if case .picture(let i) = kind { (i, matrix) } else { nil } }
    var isColored: Bool { if case .cells(_, _, _, let c, _) = kind { c } else { true } }
    init(_ k: Kind, _ m: CGAffineTransform, whole: Bool = false) { (kind, matrix, isWhole) = (k, m, whole) }
    public convenience init?(info: UnsafeMutableRawPointer?, bounds: CGRect, matrix: CGAffineTransform, xStep: CGFloat, yStep: CGFloat, tiling: CGPatternTiling, isColored: Bool, callbacks: UnsafePointer<CGPatternCallbacks>) {
        let calls = callbacks.pointee
        guard let draw = calls.drawPattern, xStep != 0, yStep != 0, !bounds.isEmpty else { return nil }
        self.init(.cells(bounds, abs(xStep), abs(yStep), colored: isColored) { draw(info, $0) }, matrix)
        if let r = calls.releaseInfo { release = { r(info) } }
    }
    deinit { release?() }
    private var made: [String: (CGImage, CGAffineTransform)] = [:]
    /// One of its cells as a picture, and the way from the px of that to the pattern's space.
    func tile(_ t: CGAffineTransform, _ tint: CGColor) -> (CGImage, CGAffineTransform)? {
        guard case .cells(let box, let dx, let dy, let colored, let draw) = kind else { return nil }
        let sx = hypot(t.a, t.b), sy = hypot(t.c, t.d), w = max(1, min(3000, Int((dx * sx).rounded()))), h = max(1, min(3000, Int((dy * sy).rounded()))), name = "\(w) \(h) \(colored ? "" : tint.description)"
        if let m = made[name] { return m }
        let list = DisplayList(), px = CGAffineTransform(a: CGFloat(w) / dx, b: 0, c: 0, d: CGFloat(h) / dy, tx: -box.minX * CGFloat(w) / dx, ty: -box.minY * CGFloat(h) / dy)
        // What is larger than the way to the next one is seen under that one.
        let across = min(8, max(0, Int((box.width / dx - 1e-6).rounded(.down)))), down = min(8, max(0, Int((box.height / dy - 1e-6).rounded(.down))))
        for j in stride(from: down, through: 0, by: -1) {
            for i in stride(from: across, through: 0, by: -1) {
                let c = CGContext(marksIn: CGSize(width: w, height: h))
                c.concatenate(CGAffineTransform(translationX: -CGFloat(i) * dx, y: -CGFloat(j) * dy).concatenating(px))
                c.clip(to: box)
                if !colored { c.setFillColor(tint); c.setStrokeColor(tint) }
                draw(c)
                c.write(into: list)
            }
        }
        let m = (CGImage(width: w, height: h, drawn: { list }), px.inverted())
        made[name] = m
        return m
    }
}
extension CGColor {
    public convenience init?(patternSpace s: CGColorSpace, pattern: CGPattern, components: UnsafePointer<CGFloat>) {
        guard s.model == .pattern else { return nil }
        self.init(s, Array(UnsafeBufferPointer(start: components, count: s.numberOfComponents + 1)), pattern)
    }
    @_spi(Modules) public convenience init(_ p: CGPattern, tint: CGColor? = nil) { self.init(CGColorSpace(patternBaseSpace: tint?.colorSpace)!, tint?.components ?? [1], p) }
}
/// How it is drawn, when it isn't one colour: `way` is what a shape goes through on its way to the device.
struct Dye {
    private let pattern: CGPattern, toDevice: CGAffineTransform, way: CGAffineTransform, tint: CGColor, detail: CGFloat
    init?(_ c: CGColor, _ pen: Pen, _ base: CGAffineTransform, _ way: CGAffineTransform, _ flip: CGFloat?, _ detail: CGFloat) {
        self.detail = detail
        guard let p = c.pattern else { return nil }
        (pattern, toDevice, self.way, tint) = (p, p.isWhole ? p.matrix : p.matrix.concatenating(CGAffineTransform(translationX: pen.phase.width, y: pen.phase.height)).concatenating(base).concatenating(p.picture != nil && flip != nil ? CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: flip!) : .identity), way, c.plain)
    }
    var ink: Ink? {
        let back = toDevice.concatenating(way.inverted())
        switch pattern.kind {
        case .cells: return pattern.tile(toDevice.concatenating(CGAffineTransform(scaleX: detail, y: detail)), tint).map { .tiles($0.0, $0.1.concatenating(back)) }
        case .shading(let s): return s.ink(back)
        case .picture(let i): return .tiles(i, back)
        }
    }
    /// Lays it over everything, in the space of the shape.
    func cover(_ list: DisplayList, _ room: CGRect, _ detail: CGFloat) {
        guard case .shading(let s) = pattern.kind else { return }
        list.save()
        list.transform(toDevice.concatenating(way.inverted()))
        s.write(into: list, seen: room.insetBy(dx: -1, dy: -1).applying(toDevice.inverted()), scale: hypot(toDevice.a, toDevice.b) * detail, pattern: true)
        list.restore()
    }
}
