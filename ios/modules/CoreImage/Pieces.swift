import CoreGraphics

// How pictures are made: each step is asked for a part, and asks those before it for what it needs of them. Light adds up as it does in the world, so bytes are turned into light first, and back at the end. y goes up.

typealias Four = SIMD4<Float>
typealias Two = SIMD2<Float>

/// Whole px. What has no end goes on for as long as numbers are of use.
struct Box: Equatable {
    var x0: Int, y0: Int, x1: Int, y1: Int
    static let far = 1 << 30, all = Box(x0: -far, y0: -far, x1: far, y1: far), none = Box(x0: 0, y0: 0, x1: 0, y1: 0)
    init(x0: Int, y0: Int, x1: Int, y1: Int) { (self.x0, self.y0, self.x1, self.y1) = (x0, y0, x1, y1) }
    init(_ x: Int, _ y: Int, _ w: Int, _ h: Int) { self.init(x0: x, y0: y, x1: x + w, y1: y + h) }
    /// All px that a rectangle touches.
    init(_ r: CGRect) {
        if r.isInfinite { self = .all; return }
        if r.isNull || r.isEmpty || !r.minX.isFinite || !r.width.isFinite { self = .none; return }
        func cut(_ v: CGFloat, _ up: Bool) -> Int { let n = v.rounded(), w = abs(v - n) < 1e-6 ? n : v.rounded(up ? .up : .down); return Int(min(CGFloat(Box.far), max(CGFloat(-Box.far), w))) }
        self.init(x0: cut(r.minX, false), y0: cut(r.minY, false), x1: cut(r.maxX, true), y1: cut(r.maxY, true))
    }
    var width: Int { x1 - x0 }
    var height: Int { y1 - y0 }
    var isEmpty: Bool { x1 <= x0 || y1 <= y0 }
    var isEndless: Bool { width >= Box.far || height >= Box.far }
    var rect: CGRect { isEmpty ? .zero : self == .all ? .infinite : CGRect(x: x0, y: y0, width: width, height: height) }
    func cut(_ o: Box) -> Box { let b = Box(x0: max(x0, o.x0), y0: max(y0, o.y0), x1: min(x1, o.x1), y1: min(y1, o.y1)); return b.isEmpty ? .none : b }
    func with(_ o: Box) -> Box { isEmpty ? o : o.isEmpty ? self : Box(x0: min(x0, o.x0), y0: min(y0, o.y0), x1: max(x1, o.x1), y1: max(y1, o.y1)) }
    func more(_ x: Int, _ y: Int) -> Box { isEmpty || self == .all ? self : Box(x0: x0 - x, y0: y0 - y, x1: x1 + x, y1: y1 + y) }
    func more(_ n: Int) -> Box { more(n, n) }
    func moved(_ x: Int, _ y: Int) -> Box { isEmpty || self == .all ? self : Box(x0: x0 + x, y0: y0 + y, x1: x1 + x, y1: y1 + y) }
}

/// Px in light, each multiplied by how much it covers, the lowest row first.
final class Piece {
    let box: Box, width: Int, px: UnsafeMutablePointer<Four>
    /// Also somebody else's: to be copied before it is changed.
    var isShared = false
    init(_ b: Box) { (box, width) = (b, b.width); px = .allocate(capacity: max(1, b.width * b.height)); px.initialize(repeating: Four(), count: max(1, b.width * b.height)) }
    deinit { px.deallocate() }
    var count: Int { width * box.height }
    func row(_ y: Int) -> UnsafeMutablePointer<Four> { px + (y - box.y0) * width }
    /// Nothing is beyond the edges.
    subscript(x: Int, y: Int) -> Four { x < box.x0 || y < box.y0 || x >= box.x1 || y >= box.y1 ? Four() : px[(y - box.y0) * width + x - box.x0] }
    /// Between the middles of four px.
    func at(_ p: Two) -> Four {
        let q = p - 0.5
        guard abs(q.x) < 1e9, abs(q.y) < 1e9 else { return Four() }
        let fx = q.x.rounded(.down), fy = q.y.rounded(.down), x = Int(fx), y = Int(fy), u = q.x - fx, v = q.y - fy
        if x + 1 < box.x0 || y + 1 < box.y0 || x >= box.x1 || y >= box.y1 { return Four() }
        let a = self[x, y], b = self[x + 1, y], c = self[x, y + 1], d = self[x + 1, y + 1], low = a + (b - a) * u, high = c + (d - c) * u
        return low + (high - low) * v
    }
    func nearest(_ p: Two) -> Four { abs(p.x) < 1e9 && abs(p.y) < 1e9 ? self[Int(p.x.rounded(.down)), Int(p.y.rounded(.up)) - 1] : Four() }
    /// The same px in another box, with nothing where there are none.
    func part(_ b: Box) -> Piece {
        if b == box { return self }
        let o = Piece(b), c = b.cut(box)
        if !c.isEmpty { for y in c.y0..<c.y1 { (o.row(y) + c.x0 - b.x0).update(from: row(y) + c.x0 - box.x0, count: c.width) } }
        return o
    }
    var own: Piece { if !isShared { return self }; let o = Piece(box); o.px.update(from: px, count: count); return o }
}

/// One making of a picture: in which light, and what was made already for several.
final class Render {
    private let work: Numbers?
    /// Whether numbers stay as a file has them: without a space to work in, and in the usual one of files.
    var isCoded: Bool { work == nil || work!.isUsual }
    private var held: [ObjectIdentifier: Piece] = [:], uses: [ObjectIdentifier: Int] = [:]
    init(_ work: Numbers?, _ root: CIImage) { self.work = work; count(root) }
    /// Light, as it is worked with here.
    func taken(_ c: Four) -> Four { work == nil || work!.isLight || c.w <= 0 ? c : covering(work!.from(light: straight(c))) }
    var isLight: Bool { work?.isLight == true }
    /// What starts from light, whatever is worked with here.
    func toLight(_ f: @escaping (Four) -> Four) -> (Four) -> Four { guard let n = work, !n.isLight else { return f }; return { f(n.light(of: $0)) } }
    /// What is known of light alone, done to the numbers that are worked with.
    func inLight(_ f: @escaping (Four) -> Four) -> (Four) -> Four {
        guard let n = work, !n.isLight else { return f }
        return { c in var l = n.light(of: c); l = f(l); return n.from(light: l) }
    }
    private func count(_ i: CIImage) { let n = uses[ObjectIdentifier(i), default: 0]; uses[ObjectIdentifier(i)] = n + 1; if n == 0 { i.from.forEach(count) } }
    /// Exactly this part of a picture, to be changed if it isn't shared.
    func paint(_ i: CIImage, _ b: Box) -> Piece {
        let key = ObjectIdentifier(i), c = b.cut(i.box)
        if c.isEmpty { return Piece(b) }
        if uses[key, default: 0] < 2 { return i.make(c, self).part(b) }
        if let was = held[key], was.box.cut(c) == c { return was.part(b) }
        let p = i.make(c, self)
        p.isShared = true
        held[key] = p
        return p.part(b)
    }
    /// For looking between px: a file is looked at as it is, and what is found turned into light then.
    func look(_ i: CIImage, _ b: Box) -> (Two) -> Four {
        let near = i.isNearest
        if !isCoded, let raw = i.raw {
            let c = b.cut(i.box), p = c.isEmpty ? Piece(.none) : raw(c, self)
            return near ? { self.taken(Light.from(p.nearest($0))) } : { self.taken(Light.from(p.at($0))) }
        }
        let p = paint(i, b.isEndless ? b.cut(i.box) : b)
        return near ? p.nearest : p.at
    }
    func color(_ c: CIColor) -> Four {
        let g = work == nil ? c.cg : c.cg.converted(to: CGColorSpace(name: isCoded ? CGColorSpace.extendedSRGB : CGColorSpace.extendedLinearSRGB)!, intent: .defaultIntent, options: nil) ?? c.cg, p = (g.components ?? [0, 0, 0, 1]).map { Float($0) }, a = Float(c.alpha)
        let v = Four(p[0] * a, p[1] * a, p[2] * a, a)
        return isCoded ? v : taken(v)
    }
}

/// Between bytes and light, as sRGB has it.
enum Light {
    static let bytes: [Float] = (0..<256).map { exact(Float($0) / 255) }
    private static let steps = 4096
    private static let table: [Float] = (0...steps + 1).map { exact(Float($0) / Float(steps)) }
    static let back: [UInt8] = (0...65_535).map { UInt8((curve(Float($0) / 65_535) * 255).rounded()) }
    static func exact(_ v: Float) -> Float { v < 0 ? -exact(-v) : v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
    static func curve(_ v: Float) -> Float { v < 0 ? -curve(-v) : v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055 }
    static func quick(_ v: Float) -> Float { guard v > 0, v < 1 else { return exact(v) }; let t = v * Float(steps), i = Int(t); return table[i] + (table[i + 1] - table[i]) * (t - Float(i)) }
    static func from(_ c: Four) -> Four {
        if c.w <= 0 { return Four() }
        if c.w >= 1 { return Four(quick(c.x), quick(c.y), quick(c.z), c.w) }
        return Four(quick(c.x / c.w) * c.w, quick(c.y / c.w) * c.w, quick(c.z / c.w) * c.w, c.w)
    }
}
func straight(_ c: Four) -> Four { if c.w == 1 || c.w == 0 { return c }; var o = c / c.w; o.w = c.w; return o }
func covering(_ c: Four) -> Four { if c.w == 1 { return c }; var o = c * c.w; o.w = c.w; return o }
func lightness(_ c: Four) -> Float { c.x * 0.2126 + c.y * 0.7152 + c.z * 0.0722 }
func within(_ v: Float) -> Float { min(1, max(0, v)) }
func smooth(_ t: Float) -> Float { let t = within(t); return t * t * (3 - 2 * t) }
func mix(_ a: Four, _ b: Four, _ t: Float) -> Four { a + (b - a) * t }
extension Two { var length: Float { (x * x + y * y).squareRoot() }; init(_ p: CGPoint) { self.init(Float(p.x), Float(p.y)) } }
