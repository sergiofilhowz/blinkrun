import CoreGraphics
import QuartzCore

// Pieces of glass that flow into each other where they are near.

/// The pieces that are drawn in one container, kept instead of drawn: what lies on them is drawn after all of them.
@_spi(Modules) @MainActor public final class GlassPool {
    struct Look { var clear: Bool, tint: CGColor?, off: Bool, what: Looks.Glazing, dark: Bool
        func isLike(_ o: Look) -> Bool { clear == o.clear && tint == o.tint && off == o.off && what == o.what && dark == o.dark } }
    private struct Piece { var shape: Outline, look: Look, share: CGFloat, union: AnyHashable? }
    private var all: [Piece] = []
    /// How near two have to be for each to know of the other.
    let spacing: CGFloat
    /// Those that are drawn now belong together with others that say the same, wherever they are.
    public var union: AnyHashable?
    public init(spacing: CGFloat) { self.spacing = spacing }

    func add(_ s: Outline, _ look: Look, _ list: DisplayList) { let (t, share) = list.standing; all.append(Piece(shape: s.applying(t), look: look, share: share, union: union)) }

    /// Draws what `body` draws with all its glass below it.
    public static func draw(into list: DisplayList, spacing: CGFloat, _ body: (DisplayList) -> Void) {
        let inner = DisplayList(), pool = GlassPool(spacing: spacing)
        inner.follow(pool)
        body(inner)
        pool.write(into: list)
        list.append(inner)
    }
    private func write(into list: DisplayList) {
        var rest: [Piece] = []
        for p in all {
            // Those of one union are one piece, as large as all of them, in the shape of the first.
            if let u = p.union, let i = rest.firstIndex(where: { $0.union == u && $0.look.isLike(p.look) }) { rest[i].shape = rest[i].shape.over(rest[i].shape.bounds.union(p.shape.bounds)) } else { rest.append(p) }
        }
        while let first = rest.first {
            // Who is near to one that is near belongs to them too.
            var near = [first], k = 0
            rest.removeFirst()
            while k < near.count {
                let b = near[k].shape.bounds
                if near[k].share == 1 { rest.removeAll { o in let close = o.share == 1 && o.look.clear == near[k].look.clear && Melt.away(b, o.shape.bounds) < spacing; if close { near.append(o) }; return close } }
                k += 1
            }
            write(near, into: list)
        }
    }
    private func write(_ near: [Piece], into list: DisplayList) {
        let first = near[0]
        func draw(_ s: Outline, _ l: Look, _ small: CGFloat?, _ nth: Int = 0) { Looks.glass(into: list, s, clear: l.clear, tint: l.tint, off: l.off, as: l.what, small: small, melted: nth, dark: l.dark) }
        if near.count == 1 {
            if first.share < 1 { list.layer(opacity: first.share) }
            draw(first.shape, first.look, nil)
            return first.share < 1 ? list.restore() : ()
        }
        let melt = Melt(near.map(\.shape), spacing), whole = Outline.path(melt.outline()), small = near.map { min($0.shape.bounds.width, $0.shape.bounds.height) }.min()
        var looks: [Look] = []
        for p in near where !looks.contains(where: { $0.isLike(p.look) }) { looks.append(p.look) }
        // A tint lies over what has none, and one that comes later over the others: a little beyond the middle between them, where it ends softly.
        looks = looks.filter { $0.tint == nil } + looks.filter { $0.tint != nil }
        for (i, l) in looks.enumerated() {
            if i == 0 { draw(whole, l, small); continue }
            list.layer()
            draw(whole, l, small, i)
            list.layer(blend: .destinationIn, filters: [.blur(1.8)])
            list.fill(.path(melt.region(near.map { $0.look.isLike(l) }, over: 1.3)), .color(CGColor(gray: 0, alpha: 1)))
            list.restore()
            list.restore()
        }
    }
}

/// Shapes as how far each point is from them. Where two are about as far, less is left of both: a neck grows between them, the thicker the more their edges
/// face each other. Two that go the same way there don't know of each other.
struct Melt {
    private let shapes: [(Outline, CGRect, [[CGPoint]])], spacing: CGFloat
    init(_ all: [Outline], _ spacing: CGFloat) {
        self.spacing = spacing
        shapes = all.map { s in
            switch s {
            case .rounded(let r, let radii, let smooth) where smooth && radii.allSatisfy({ $0 == radii[0] }) && max(r.width, r.height) > 2 * radii[0] + 0.01:
                // A quarter of it, from its middle: corners that bend as the system's do are seen beside a neck too.
                let w = r.width / 2, h = r.height / 2, n = radii[0]
                return (s, r, [[CGPoint(x: w, y: 0)] + Self.half(h / n).map { CGPoint(x: w - $0.x * n, y: h - $0.y * n) } + Self.half(w / n).reversed().dropFirst().map { CGPoint(x: w - $0.y * n, y: h - $0.x * n) } + [CGPoint(x: 0, y: h)]])
            case .rect, .rounded: return (s, s.bounds, [])
            case .ellipse(let r) where abs(r.width - r.height) < 0.01: return (.rounded(r, r.width / 2), r, [])
            default: return (s, s.bounds, s.path.flat())
            }
        }
    }
    /// Half a corner of a layer, from a side that has room for so many radii to the middle of the corner: how far from the side, and how far along it from the corner. `between` in
    /// packages/ios/src/paint/corner.kova has the law.
    private static func half(_ room: CGFloat) -> [CGPoint] {
        let wide: [(CGFloat, CGFloat)] = [(0, 1.528665), (0.00658, 0.99467), (0.01362, 0.82594), (0.07825, 0.63133), (0.11868, 0.508265), (0.195418, 0.39021), (0.292893, 0.292893)]
        let reach = min(max(room, 1), wide[0].1), k = (reach - 1) / (wide[0].1 - 1), pieces = 10
        var out: [CGPoint] = []
        for i in 0...2 * pieces {
            let from = i <= pieces ? 0 : 3, t = CGFloat(i) / CGFloat(pieces) - CGFloat(from / 3), u = 1 - t, part = [u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t]
            var x: CGFloat = 0, y: CGFloat = 0
            for n in 0..<4 { x += wide[from + n].0 * part[n]; y += wide[from + n].1 * part[n] }
            if y > reach { continue }
            let round = 1 - (1 - max(1 - y, 0) * max(1 - y, 0)).squareRoot()
            out.append(CGPoint(x: round + (x - round) * k, y: y))
        }
        return out
    }
    static func away(_ a: CGRect, _ b: CGRect) -> CGFloat { let x = max(0, max(a.minX, b.minX) - min(a.maxX, b.maxX)), y = max(0, max(a.minY, b.minY) - min(a.maxY, b.maxY)); return (x * x + y * y).squareRoot() }

    /// How far a point is, below 0 inside, and which way it becomes more.
    private typealias Far = (d: CGFloat, x: CGFloat, y: CGFloat)
    private func away(_ i: Int, _ p: CGPoint) -> Far {
        let (s, r, lines) = shapes[i]
        var round: CGFloat = 0
        switch s {
        case .rect: break
        case .rounded where !lines.isEmpty:
            let x = abs(p.x - r.midX), y = abs(p.y - r.midY), all = lines[0]
            var best = CGFloat.infinity, d = CGPoint.zero, isIn = false
            for i in 1..<all.count {
                let a = all[i - 1], dx = all[i].x - a.x, dy = all[i].y - a.y, u = x - a.x, v = y - a.y, t = max(0, min(1, (u * dx + v * dy) / (dx * dx + dy * dy))), e = u - dx * t, f = v - dy * t
                if e * e + f * f < best { (best, d, isIn) = (e * e + f * f, CGPoint(x: e, y: f), dx * v - dy * u > 0) }
            }
            let long = isIn ? -best.squareRoot() : best.squareRoot()
            return long == 0 ? (0, 0, 0) : (long, (p.x < r.midX ? -d.x : d.x) / long, (p.y < r.midY ? -d.y : d.y) / long)
        case .rounded(_, let radii, _): round = radii[p.y < r.midY ? p.x < r.midX ? 0 : 1 : p.x < r.midX ? 3 : 2]
        default:
            var best = CGFloat.infinity, inside = false, way = CGPoint.zero
            for l in lines where l.count > 1 {
                var a = l[l.count - 1]
                for b in l {
                    let dx = b.x - a.x, dy = b.y - a.y, long = dx * dx + dy * dy, t = long > 0 ? max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / long)) : 0, x = a.x + dx * t - p.x, y = a.y + dy * t - p.y
                    if x * x + y * y < best { best = x * x + y * y; way = CGPoint(x: -x, y: -y) }
                    if (a.y > p.y) != (b.y > p.y), p.x < a.x + (p.y - a.y) / (b.y - a.y) * dx { inside.toggle() }
                    a = b
                }
            }
            let d = inside ? -best.squareRoot() : best.squareRoot()
            return d == 0 ? (0, 0, 0) : (d, way.x / d, way.y / d)
        }
        round = min(round, r.width / 2, r.height / 2)
        let x = abs(p.x - r.midX) - r.width / 2 + round, y = abs(p.y - r.midY) - r.height / 2 + round, u = max(x, 0), v = max(y, 0), long = (u * u + v * v).squareRoot()
        let (gx, gy): (CGFloat, CGFloat) = long > 0 ? (u / long, v / long) : x > y ? (1, 0) : (0, 1)
        return (long + min(max(x, y), 0) - round, p.x < r.midX ? -gx : gx, p.y < r.midY ? -gy : gy)
    }
    private func all(_ p: CGPoint) -> CGFloat {
        var d = away(0, p)
        for i in 1..<shapes.count {
            let e = away(i, p), near = d.d < e.d ? d : e, other = d.d < e.d ? e : d
            let most = spacing * (1 - d.x * e.x - d.y * e.y) / 2, h = most - other.d + near.d
            if h <= 0 { d = near; continue }
            let part = h / (2 * most)
            d = (near.d - h * part / 2, near.x + (other.x - near.x) * part, near.y + (other.y - near.y) * part)
        }
        return d.d
    }
    private var bounds: CGRect { shapes.dropFirst().reduce(shapes[0].1) { $0.union($1.1) } }

    /// The edge of all of them together.
    func outline() -> CGPath { Self.edge(bounds.insetBy(dx: -4 - spacing / 4, dy: -4 - spacing / 4), all) }
    /// Where some of them are nearer than all others, and so far beyond, far around them too.
    func region(_ mine: [Bool], over: CGFloat) -> CGPath {
        let r = bounds.insetBy(dx: -60, dy: -60)
        func nearest(_ own: Bool, _ p: CGPoint) -> CGFloat { var d = CGFloat.infinity; for i in shapes.indices where mine[i] == own { d = min(d, away(i, p).d) }; return d }
        // At the sides of the room it ends, so that there is an edge all around.
        return Self.edge(r.insetBy(dx: -4, dy: -4)) { p in max(nearest(true, p) - nearest(false, p) - 2 * over, r.minX - p.x, p.x - r.maxX, r.minY - p.y, p.y - r.maxY) }
    }

    /// The line along which a distance is 0, by the cells of a grid that it goes through. `f` rises by no more than 2 a point.
    private static func edge(_ room: CGRect, _ f: (CGPoint) -> CGFloat) -> CGPath {
        let step: CGFloat = 1.5, wide = Int((room.width / step).rounded(.up)) + 1, high = Int((room.height / step).rounded(.up)) + 1, block = 8
        var known = [CGFloat](repeating: .nan, count: wide * high)
        func at(_ x: Int, _ y: Int) -> CGFloat {
            let i = y * wide + x
            if known[i].isNaN { let d = f(CGPoint(x: room.minX + CGFloat(x) * step, y: room.minY + CGFloat(y) * step)); known[i] = d == 0 ? 1e-6 : d }
            return known[i]
        }
        // A point on an edge of a cell: the one to the right of a corner, or the one down from it.
        func point(_ id: Int) -> CGPoint {
            let x = id / 2 % wide, y = id / 2 / wide, down = id % 2 == 1, a = at(x, y), b = down ? at(x, y + 1) : at(x + 1, y), t = a / (a - b)
            return CGPoint(x: room.minX + (CGFloat(x) + (down ? 0 : t)) * step, y: room.minY + (CGFloat(y) + (down ? t : 0)) * step)
        }
        var next: [Int: Int] = [:]
        let most = 2 * step * CGFloat(block) * 0.71 + step
        for by in stride(from: 0, to: high - 1, by: block) {
            for bx in stride(from: 0, to: wide - 1, by: block) {
                if abs(at(min(bx + block / 2, wide - 1), min(by + block / 2, high - 1))) > most { continue }
                for y in by..<min(by + block, high - 1) {
                    for x in bx..<min(bx + block, wide - 1) {
                        let a = at(x, y), b = at(x + 1, y), c = at(x + 1, y + 1), d = at(x, y + 1)
                        let kind = (a < 0 ? 1 : 0) | (b < 0 ? 2 : 0) | (c < 0 ? 4 : 0) | (d < 0 ? 8 : 0)
                        if kind == 0 || kind == 15 { continue }
                        let i = y * wide + x, top = 2 * i, left = 2 * i + 1, bottom = 2 * (i + wide), right = 2 * (i + 1) + 1
                        // With the inside always on the same hand, each line begins where another one ends.
                        switch kind {
                        case 1: next[left] = top
                        case 2: next[top] = right
                        case 3: next[left] = right
                        case 4: next[right] = bottom
                        case 5: if a + b + c + d < 0 { next[left] = bottom; next[right] = top } else { next[left] = top; next[right] = bottom }
                        case 6: next[top] = bottom
                        case 7: next[left] = bottom
                        case 8: next[bottom] = left
                        case 9: next[bottom] = top
                        case 10: if a + b + c + d < 0 { next[top] = left; next[bottom] = right } else { next[top] = right; next[bottom] = left }
                        case 11: next[bottom] = right
                        case 12: next[right] = left
                        case 13: next[right] = top
                        default: next[top] = left
                        }
                    }
                }
            }
        }
        let out = CGMutablePath()
        for first in next.keys.sorted() where next[first] != nil {
            var id = first
            out.move(to: point(id))
            while let to = next.removeValue(forKey: id) { id = to; if to != first { out.addLine(to: point(to)) } }
            out.closeSubpath()
        }
        return out
    }
}

extension Outline {
    /// Moved and made larger or smaller; what is turned or slanted becomes a path.
    func applying(_ t: CGAffineTransform) -> Outline {
        if t.isIdentity { return self }
        guard t.b == 0, t.c == 0, t.a > 0, abs(t.a - t.d) < 1e-6 else { let p = CGMutablePath(); p.addPath(path, transform: t); return .path(p) }
        switch self {
        case .rect(let r): return .rect(r.applying(t))
        case .ellipse(let r): return .ellipse(r.applying(t))
        case .rounded(let r, let radii, let smooth): return .rounded(r.applying(t), radii.map { $0 * t.a }, smooth: smooth)
        case .path(let p): let q = CGMutablePath(); q.addPath(p, transform: t); return .path(q)
        }
    }
    /// The same kind of shape over another room.
    func over(_ r: CGRect) -> Outline {
        let b = bounds
        switch self {
        case .rect: return .rect(r)
        case .ellipse: return .ellipse(r)
        case .rounded(_, let radii, let smooth):
            // Ends that are round stay so.
            if radii.allSatisfy({ $0 * 2 > min(b.width, b.height) - 0.01 }) { let n = min(r.width, r.height) / 2; return .rounded(r, [n, n, n, n], smooth: smooth) }
            return .rounded(r, radii, smooth: smooth)
        case .path: guard b.width > 0, b.height > 0 else { return .rect(r) }; return applying(CGAffineTransform(translationX: -b.minX, y: -b.minY).concatenating(CGAffineTransform(scaleX: r.width / b.width, y: r.height / b.height)).concatenating(CGAffineTransform(translationX: r.minX, y: r.minY)))
        }
    }
}
