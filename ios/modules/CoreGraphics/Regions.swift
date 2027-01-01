import Foundation

// Outlines as regions: the outline of a pen that goes along a path, two regions as one, and a part of a path. Curves go in
// and come out as short straight lines, a two-thousandth of the size away from the curve at most.

extension PathStep {
    fileprivate var isSomewhere: Bool {
        func all(_ p: CGPoint...) -> Bool { p.allSatisfy { $0.x.isFinite && $0.y.isFinite } }
        return switch self {
        case .move(let p), .line(let p): all(p)
        case .quad(let p, let c): all(p, c)
        case .curve(let c, let d, let p): all(c, d, p)
        case .close: true
        }
    }
}

extension CGPath {
    fileprivate struct Part { var points: [CGPoint], smooth: [Bool], closed = false }
    fileprivate func parts() -> [Part] {
        let size = boundingBox, near = max(1e-6, max(size.width, size.height) / 2000)
        // Something that goes on without an end, or to no place at all, has no outline.
        guard steps.allSatisfy({ $0.isSomewhere }) else { return [] }
        var out: [Part] = [], from = CGPoint.zero, begin = CGPoint.zero
        func to(_ p: CGPoint, _ inside: Bool = false) {
            if out.isEmpty || out[out.count - 1].closed { out.append(Part(points: [from], smooth: [false])) }
            if p != from { out[out.count - 1].points.append(p); out[out.count - 1].smooth.append(inside) }
            from = p
        }
        func count(_ bend: CGFloat) -> Int { max(2, min(64, Int((0.75 * bend / near).squareRoot().rounded(.up)))) }
        for step in steps {
            switch step {
            case .move(let p): out.append(Part(points: [p], smooth: [false])); (from, begin) = (p, p)
            case .line(let p): to(p)
            case .quad(let p, let c):
                let a = from, n = count(hypot(a.x - 2 * c.x + p.x, a.y - 2 * c.y + p.y))
                for i in 1...n { let t = CGFloat(i) / CGFloat(n), u = 1 - t; to(CGPoint(x: u * u * a.x + 2 * u * t * c.x + t * t * p.x, y: u * u * a.y + 2 * u * t * c.y + t * t * p.y), i < n) }
            case .curve(let c, let d, let p):
                let a = from, n = count(max(hypot(a.x - 2 * c.x + d.x, a.y - 2 * c.y + d.y), hypot(c.x - 2 * d.x + p.x, c.y - 2 * d.y + p.y)))
                for i in 1...n {
                    let t = CGFloat(i) / CGFloat(n), u = 1 - t, w = u * u * u, x = 3 * u * u * t, y = 3 * u * t * t, z = t * t * t
                    to(i == n ? p : CGPoint(x: w * a.x + x * c.x + y * d.x + z * p.x, y: w * a.y + x * c.y + y * d.y + z * p.y), i < n)
                }
            case .close:
                guard let last = out.indices.last, !out[last].closed else { continue }
                if out[last].points.count > 1, out[last].points.first == out[last].points.last { out[last].points.removeLast(); out[last].smooth.removeLast() }
                out[last].closed = true
                from = begin
            }
        }
        return out
    }

    // MARK: A pen along it

    public func copy(strokingWithWidth width: CGFloat, lineCap cap: CGLineCap, lineJoin join: CGLineJoin, miterLimit: CGFloat, transform t: CGAffineTransform = .identity) -> CGPath {
        let out = CGMutablePath(), r = width / 2
        guard r > 0 else { return out }
        func add(_ all: [CGPoint]) { guard all.count > 2 else { return }; out.addLines(between: all, transform: t); out.closeSubpath() }
        /// Half a turn, or less, around a point.
        func arc(_ c: CGPoint, _ from: CGFloat, _ sweep: CGFloat) -> [CGPoint] { let n = max(1, Int((abs(sweep) / (.pi / 12)).rounded(.up))); return (0...n).map { let a = from + sweep * CGFloat($0) / CGFloat(n); return CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a)) } }
        for part in parts() {
            let p = part.points, n = p.count
            if n == 1 {
                guard part.closed || cap != .butt else { continue }
                if cap == .round { add(Array(arc(p[0], 0, 2 * .pi).dropLast())) } else if cap == .square { add([(-r, -r), (r, -r), (r, r), (-r, r)].map { CGPoint(x: p[0].x + $0.0, y: p[0].y + $0.1) }) }
                continue
            }
            let count = part.closed ? n : n - 1
            let ways = (0..<count).map { i -> CGPoint in let a = p[i], b = p[(i + 1) % n], l = hypot(b.x - a.x, b.y - a.y); return CGPoint(x: (b.x - a.x) / l, y: (b.y - a.y) / l) }
            /// The side of the pen between two pieces, going along `u` and then along `v`.
            func corner(_ c: CGPoint, _ u: CGPoint, _ v: CGPoint, _ smooth: Bool) -> [CGPoint] {
                let a = CGPoint(x: c.x + r * u.y, y: c.y - r * u.x), b = CGPoint(x: c.x + r * v.y, y: c.y - r * v.x), cross = u.x * v.y - u.y * v.x, dot = u.x * v.x + u.y * v.y
                if abs(cross) < 1e-6, dot > 0 { return [a] }
                if cross < 0 { return smooth ? [a, b] : [a, c, b] }
                if smooth, dot > 0.9 { return [a, b] }
                switch join {
                case .round: return arc(c, atan2(-u.x, u.y), atan2(cross, dot))
                case .miter:
                    // As far as the miter limit lets the tip go.
                    let half = ((1 + dot) / 2).squareRoot()
                    guard half > 1e-6, 1 / half <= miterLimit else { return [a, b] }
                    let m = CGPoint(x: u.y + v.y, y: -u.x - v.x), l = hypot(m.x, m.y)
                    return [CGPoint(x: c.x + m.x / l * r / half, y: c.y + m.y / l * r / half)]
                case .bevel: return [a, b]
                }
            }
            func back(_ w: CGPoint) -> CGPoint { CGPoint(x: -w.x, y: -w.y) }
            if part.closed, n > 2 {
                add((0..<n).flatMap { corner(p[$0], ways[($0 + n - 1) % n], ways[$0], part.smooth[$0]) })
                add((0..<n).reversed().flatMap { corner(p[$0], back(ways[$0]), back(ways[($0 + n - 1) % n]), part.smooth[$0]) })
                continue
            }
            func end(_ c: CGPoint, _ w: CGPoint) -> [CGPoint] {
                let a = CGPoint(x: c.x + r * w.y, y: c.y - r * w.x), b = CGPoint(x: c.x - r * w.y, y: c.y + r * w.x)
                switch cap { case .butt: return [a, b]; case .square: return [CGPoint(x: a.x + r * w.x, y: a.y + r * w.y), CGPoint(x: b.x + r * w.x, y: b.y + r * w.y)]; case .round: return arc(c, atan2(-w.x, w.y), .pi) }
            }
            let last = min(count, n - 1)
            var all: [CGPoint] = []
            for i in 1..<max(1, last) { all += corner(p[i], ways[i - 1], ways[i], part.smooth[i]) }
            all += end(p[last], ways[last - 1])
            for i in (1..<max(1, last)).reversed() { all += corner(p[i], back(ways[i]), back(ways[i - 1]), part.smooth[i]) }
            add(all + end(p[0], back(ways[0])))
        }
        return out
    }
    public func copy(dashingWithPhase phase: CGFloat, lengths: [CGFloat], transform t: CGAffineTransform = .identity) -> CGPath {
        let out = CGMutablePath(), whole = lengths.reduce(0, +) * (lengths.count % 2 == 1 ? 2 : 1)
        guard whole > 0 else { out.addPath(self, transform: t); return out }
        for part in parts() where part.points.count > 1 {
            var left = phase.truncatingRemainder(dividingBy: whole), i = 0
            if left < 0 { left += whole }
            while left >= lengths[i % lengths.count] { left -= lengths[i % lengths.count]; i += 1 }
            var room = lengths[i % lengths.count] - left
            let p = part.closed ? part.points + [part.points[0]] : part.points
            if i % 2 == 0 { out.move(to: p[0], transform: t) }
            for (a, b) in zip(p, p.dropFirst()) {
                let l = hypot(b.x - a.x, b.y - a.y)
                var at: CGFloat = 0
                while l - at > room {
                    at += room
                    let q = CGPoint(x: a.x + (b.x - a.x) * at / l, y: a.y + (b.y - a.y) * at / l)
                    i % 2 == 0 ? out.addLine(to: q, transform: t) : out.move(to: q, transform: t)
                    i += 1
                    room = max(1e-6, lengths[i % lengths.count])
                }
                room -= l - at
                if i % 2 == 0 { out.addLine(to: b, transform: t) }
            }
        }
        return out
    }

    // MARK: A part of it, by its length

    private static func mix(_ p: CGPoint, _ q: CGPoint, _ t: CGFloat) -> CGPoint { CGPoint(x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t) }
    /// Every piece as the four points of a curve, and how long it is up to each sixteenth.
    private var measured: [(p: [CGPoint], straight: Bool, sums: [CGFloat], fresh: Bool)] {
        var pieces: [(p: [CGPoint], straight: Bool, sums: [CGFloat], fresh: Bool)] = [], from = CGPoint.zero, begin = CGPoint.zero, fresh = true
        for step in steps {
            var p: [CGPoint], straight = false
            switch step {
            case .move(let q): (from, begin, fresh) = (q, q, true); continue
            case .line(let q): p = [from, Self.mix(from, q, 1 / 3), Self.mix(from, q, 2 / 3), q]; straight = true
            case .close: p = [from, Self.mix(from, begin, 1 / 3), Self.mix(from, begin, 2 / 3), begin]; straight = true
            case .quad(let q, let c): p = [from, Self.mix(from, c, 2 / 3), Self.mix(q, c, 2 / 3), q]
            case .curve(let c, let d, let q): p = [from, c, d, q]
            }
            var sums: [CGFloat] = [0], was = p[0]
            for i in 1...16 { let q = Self.halves(p, CGFloat(i) / 16).0[3]; sums.append(sums[i - 1] + hypot(q.x - was.x, q.y - was.y)); was = q }
            pieces.append((p, straight, sums, fresh))
            (from, fresh) = (p[3], false)
        }
        return pieces
    }
    @_spi(Modules) public var length: CGFloat { measured.reduce(0) { $0 + $1.sums[16] } }
    public func part(from a: CGFloat, to b: CGFloat) -> CGPath {
        let a = max(0, min(1, a)), b = max(0, min(1, b)), out = CGMutablePath()
        guard a < b else { return out }
        if a == 0, b == 1 { return self }
        let pieces = measured
        let whole = pieces.reduce(0) { $0 + $1.sums[16] }, (low, high) = (a * whole, b * whole)
        var at: CGFloat = 0, broken = true
        for one in pieces {
            let l = one.sums[16]
            defer { at += l }
            guard l > 0, at + l > low, at < high else { broken = true; continue }
            func time(_ s: CGFloat) -> CGFloat { if s <= 0 { return 0 }; if s >= l { return 1 }; let i = one.sums.firstIndex { $0 >= s }!; return (CGFloat(i - 1) + (s - one.sums[i - 1]) / max(1e-12, one.sums[i] - one.sums[i - 1])) / 16 }
            let t0 = time(low - at), t1 = time(high - at), rest = Self.halves(one.p, t0).1, p = t1 >= 1 ? rest : Self.halves(rest, (t1 - t0) / max(1e-12, 1 - t0)).0
            if broken || one.fresh { out.move(to: p[0]); broken = false }
            one.straight ? out.addLine(to: p[3]) : out.addCurve(to: p[3], control1: p[1], control2: p[2])
        }
        return out
    }
    private static func halves(_ p: [CGPoint], _ t: CGFloat) -> ([CGPoint], [CGPoint]) {
        func mix(_ p: CGPoint, _ q: CGPoint) -> CGPoint { CGPoint(x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t) }
        let a = mix(p[0], p[1]), b = mix(p[1], p[2]), c = mix(p[2], p[3]), d = mix(a, b), e = mix(b, c), f = mix(d, e)
        return ([p[0], a, d, f], [f, e, c, p[3]])
    }

    // MARK: Two as one

    public func normalized(using rule: CGPathFillRule = .winding) -> CGPath { Regions.make(self, CGPath(), rule) { a, _ in a } }
    public func union(_ o: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { Regions.make(self, o, rule) { $0 || $1 } }
    public func subtracting(_ o: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { Regions.make(self, o, rule) { $0 && !$1 } }
    public func intersection(_ o: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { Regions.make(self, o, rule) { $0 && $1 } }
    public func symmetricDifference(_ o: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { Regions.make(self, o, rule) { $0 != $1 } }
    public func intersects(_ o: CGPath, using rule: CGPathFillRule = .winding) -> Bool { boundingBoxOfPath.intersects(o.boundingBoxOfPath) && !intersection(o, using: rule).isEmpty }
    /// Each region with the holes in it.
    public func componentsSeparated(using rule: CGPathFillRule = .winding) -> [CGPath] {
        let rings = normalized(using: rule).parts().map { p in let m = CGMutablePath(); m.addLines(between: p.points); m.closeSubpath(); return (path: m, first: p.points[0], box: m.boundingBox) }
        // What lies in an odd number of others is a hole, in the smallest of them.
        let around = rings.indices.map { i in rings.indices.filter { $0 != i && rings[$0].box.contains(rings[i].box) && rings[$0].path.contains(rings[i].first) } }
        return rings.indices.filter { around[$0].count % 2 == 0 }.map { i in
            for k in rings.indices where around[k].count == around[i].count + 1 && around[k].contains(i) { rings[i].path.addPath(rings[k].path) }
            return rings[i].path.copy()!
        }
    }
    /// Without curves: each is halved until none of its pieces is further from it than that.
    public func flattened(threshold: CGFloat) -> CGPath {
        let out = CGMutablePath()
        var from = CGPoint.zero, begin = CGPoint.zero
        func count(_ bend: CGFloat) -> Int { var n = 1; while bend / CGFloat(n * n) > threshold, n < 1 << 12 { n *= 2 }; return n }
        for step in steps {
            switch step {
            case .move(let p): out.move(to: p); (from, begin) = (p, p)
            case .line(let p): out.addLine(to: p); from = p
            case .close: out.closeSubpath(); from = begin
            case .quad(let p, let c):
                let a = from, n = count(hypot(a.x - 2 * c.x + p.x, a.y - 2 * c.y + p.y) / 4)
                for i in 1...n { let t = CGFloat(i) / CGFloat(n), u = 1 - t; out.addLine(to: CGPoint(x: u * u * a.x + 2 * u * t * c.x + t * t * p.x, y: u * u * a.y + 2 * u * t * c.y + t * t * p.y)) }
                from = p
            case .curve(let c, let d, let p):
                let a = from, n = count(0.75 * max(hypot(a.x - 2 * c.x + d.x, a.y - 2 * c.y + d.y), hypot(c.x - 2 * d.x + p.x, c.y - 2 * d.y + p.y)))
                for i in 1...n { let t = CGFloat(i) / CGFloat(n), u = 1 - t, (w, x, y, z) = (u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t); out.addLine(to: i == n ? p : CGPoint(x: w * a.x + x * c.x + y * d.x + z * p.x, y: w * a.y + x * c.y + y * d.y + z * p.y)) }
                from = p
            }
        }
        return out
    }
    /// What of the line itself is in the other's region, or out of it. Its edge is in.
    public func lineIntersection(_ o: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { line(o, rule, within: true) }
    public func lineSubtracting(_ o: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { line(o, rule, within: false) }
    private func line(_ o: CGPath, _ rule: CGPathFillRule, within: Bool) -> CGPath {
        let out = CGMutablePath(), edges = o.parts().flatMap { p in zip(p.points, p.points.dropFirst() + [p.points[0]]).map { ($0, $1) } }, size = boundingBox.union(o.boundingBox), near = max(1e-9, max(size.width, size.height) * 1e-9)
        for part in parts() {
            var open = false
            for (a, b) in zip(part.points, part.closed ? part.points.dropFirst() + [part.points[0]] : Array(part.points.dropFirst())) {
                let u = CGPoint(x: b.x - a.x, y: b.y - a.y), l = hypot(u.x, u.y)
                guard l > 0 else { continue }
                var cuts: [CGFloat] = [0, 1]
                for (c, d) in edges {
                    let v = CGPoint(x: d.x - c.x, y: d.y - c.y), w = CGPoint(x: c.x - a.x, y: c.y - a.y), cross = u.x * v.y - u.y * v.x
                    if abs(cross) > 1e-12 * l * hypot(v.x, v.y) { let s = (w.x * v.y - w.y * v.x) / cross, t = (w.x * u.y - w.y * u.x) / cross; if s > 0, s < 1, t >= 0, t <= 1 { cuts.append(s) } }
                    else if abs(w.x * u.y - w.y * u.x) <= near * l { for q in [c, d] { let s = ((q.x - a.x) * u.x + (q.y - a.y) * u.y) / (l * l); if s > 0, s < 1 { cuts.append(s) } } }
                }
                cuts.sort()
                for (s, t) in zip(cuts, cuts.dropFirst()) where t - s > 1e-12 {
                    let m = CGPoint(x: a.x + u.x * (s + t) / 2, y: a.y + u.y * (s + t) / 2)
                    let edge = edges.contains { c, d in let v = CGPoint(x: d.x - c.x, y: d.y - c.y), n = hypot(v.x, v.y), x = (m.x - c.x) * v.x + (m.y - c.y) * v.y; return n > 0 && abs((m.x - c.x) * v.y - (m.y - c.y) * v.x) <= near * n && x >= 0 && x <= n * n }
                    guard (edge || o.contains(m, using: rule)) == within else { open = false; continue }
                    if !open { out.move(to: CGPoint(x: a.x + u.x * s, y: a.y + u.y * s)); open = true }
                    out.addLine(to: t == 1 ? b : CGPoint(x: a.x + u.x * t, y: a.y + u.y * t))
                }
            }
        }
        return out
    }
}

/// Every line of both is cut where another meets it; of the pieces, those with the region on one side only are its edge.
private enum Regions {
    struct Dot: Hashable { var x: Int, y: Int }
    struct Edge { var a: Dot, b: Dot, one: Int, two: Int }

    static func make(_ first: CGPath, _ second: CGPath, _ rule: CGPathFillRule, _ keep: (Bool, Bool) -> Bool) -> CGPath {
        let out = CGMutablePath(), all = [first, second].map { $0.parts().filter { $0.points.count > 2 } }
        let box = CGPath.box(all.flatMap { $0.flatMap(\.points) })
        guard !box.isNull, max(box.width, box.height) > 0 else { return out }
        // Points on a fine grid, so that those that meet are the same; halves, quarters… lie on it.
        let grid = pow(2, (log2(CGFloat(1 << 22) / max(box.width, box.height))).rounded(.down))
        var own: [Dot: CGPoint] = [:]
        func dot(_ p: CGPoint) -> Dot { Dot(x: Int(((p.x - box.minX) * grid).rounded()), y: Int(((p.y - box.minY) * grid).rounded())) }
        var edges: [Edge] = []
        for (which, parts) in all.enumerated() {
            for part in parts {
                let d = part.points.map { p in let q = dot(p); if own[q] == nil { own[q] = p }; return q }
                for i in d.indices { let (a, b) = (d[i], d[(i + 1) % d.count]); if a != b { edges.append(Edge(a: a, b: b, one: which == 0 ? 1 : 0, two: which)) } }
            }
        }
        for _ in 0..<3 { let cut = split(edges); let done = cut.count == edges.count; edges = cut; if done { break } }
        edges = together(edges)
        func inside(_ n: Int) -> Bool { rule == .winding ? n != 0 : n & 1 != 0 }
        var from: [Dot: [Dot]] = [:], order: [Dot] = []
        for (i, e) in edges.enumerated() {
            let (right, left) = sides(i, e, edges), r = keep(inside(right.0), inside(right.1)), l = keep(inside(left.0), inside(left.1))
            guard r != l else { continue }
            let (a, b) = l ? (e.a, e.b) : (e.b, e.a)
            if from[a] == nil { order.append(a) }
            from[a, default: []].append(b)
        }
        func point(_ d: Dot) -> CGPoint { own[d] ?? CGPoint(x: CGFloat(d.x) / grid + box.minX, y: CGFloat(d.y) / grid + box.minY) }
        for start in order {
            while let next = from[start]?.popLast() {
                var ring = [start], was = start, at = next
                while at != start, let ways = from[at], !ways.isEmpty {
                    // Where several meet, the one that turns the most to the same side keeps each ring simple.
                    let angle = atan2(Double(at.y - was.y), Double(at.x - was.x))
                    func turn(_ d: Dot) -> Double { var t = atan2(Double(d.y - at.y), Double(d.x - at.x)) - angle; if t <= -Double.pi { t += 2 * .pi }; if t > .pi { t -= 2 * .pi }; return t }
                    let best = ways.count == 1 ? 0 : ways.indices.max { turn(ways[$0]) < turn(ways[$1]) }!
                    ring.append(at)
                    was = at
                    at = from[at]!.remove(at: best)
                }
                ring = ring.indices.filter { i in
                    let (a, b, c) = (ring[(i + ring.count - 1) % ring.count], ring[i], ring[(i + 1) % ring.count])
                    return (b.x - a.x) * (c.y - b.y) != (b.y - a.y) * (c.x - b.x)
                }.map { ring[$0] }
                if ring.count > 2 { out.addLines(between: ring.map(point)); out.closeSubpath() }
            }
        }
        return out
    }
    /// How often each region winds around, right and left of the middle of an edge.
    private static func sides(_ i: Int, _ e: Edge, _ all: [Edge]) -> ((Int, Int), (Int, Int)) {
        // Twice the middle, to stay on whole numbers; along x, or along y for an edge that lies flat.
        let flat = e.a.y == e.b.y, mx = e.a.x + e.b.x, my = e.a.y + e.b.y
        var one = 0, two = 0
        for (j, o) in all.enumerated() where j != i {
            let (ax, ay, bx, by, px, py) = flat ? (2 * o.a.y, 2 * o.a.x, 2 * o.b.y, 2 * o.b.x, my, mx) : (2 * o.a.x, 2 * o.a.y, 2 * o.b.x, 2 * o.b.y, mx, my)
            guard (ay <= py) != (by <= py), max(ax, bx) > px else { continue }
            if min(ax, bx) <= px, Double(ax) + Double(py - ay) / Double(by - ay) * Double(bx - ax) <= Double(px) { continue }
            let way = (by > ay) != flat ? 1 : -1
            one += way * o.one; two += way * o.two
        }
        // What the edge itself adds is on the other side of it.
        let up = flat ? e.b.x < e.a.x : e.b.y > e.a.y, way = up ? 1 : -1, far = (one, two), near = (one + way * e.one, two + way * e.two)
        // Going up, what is towards larger x is on the left as y grows downwards; the edge is turned to have the region there.
        let leftIsFar = flat ? e.b.x > e.a.x : e.b.y < e.a.y
        return leftIsFar ? (near, far) : (far, near)
    }
    private static func together(_ edges: [Edge]) -> [Edge] {
        var at: [[Int]: Int] = [:], out: [Edge] = []
        for e in edges {
            let turned = (e.a.x, e.a.y) > (e.b.x, e.b.y), (a, b) = turned ? (e.b, e.a) : (e.a, e.b), s = turned ? -1 : 1, key = [a.x, a.y, b.x, b.y]
            if let i = at[key] { out[i].one += s * e.one; out[i].two += s * e.two } else { at[key] = out.count; out.append(Edge(a: a, b: b, one: s * e.one, two: s * e.two)) }
        }
        return out.filter { $0.one != 0 || $0.two != 0 }
    }
    private static func split(_ edges: [Edge]) -> [Edge] {
        let order = edges.indices.sorted { min(edges[$0].a.x, edges[$0].b.x) < min(edges[$1].a.x, edges[$1].b.x) }
        var cuts = [[Dot]](repeating: [], count: edges.count)
        for (n, i) in order.enumerated() {
            let e = edges[i], right = max(e.a.x, e.b.x), top = min(e.a.y, e.b.y), bottom = max(e.a.y, e.b.y)
            for j in order[(n + 1)...] {
                let o = edges[j]
                if min(o.a.x, o.b.x) > right { break }
                guard min(o.a.y, o.b.y) <= bottom, max(o.a.y, o.b.y) >= top else { continue }
                let (ux, uy) = (Double(e.b.x - e.a.x), Double(e.b.y - e.a.y)), (vx, vy) = (Double(o.b.x - o.a.x), Double(o.b.y - o.a.y)), (wx, wy) = (Double(o.a.x - e.a.x), Double(o.a.y - e.a.y))
                let cross = ux * vy - uy * vx, lu = (ux * ux + uy * uy).squareRoot(), lv = (vx * vx + vy * vy).squareRoot()
                // An end that lies on the other, within a step of the grid.
                func on(_ p: Dot, _ a: Dot, _ x: Double, _ y: Double, _ l: Double) -> Bool { let (px, py) = (Double(p.x - a.x), Double(p.y - a.y)), t = px * x + py * y; return abs(px * y - py * x) <= l && t > 0 && t < l * l }
                var met = false
                for p in [o.a, o.b] where on(p, e.a, ux, uy, lu) { cuts[i].append(p); met = true }
                for p in [e.a, e.b] where on(p, o.a, vx, vy, lv) { cuts[j].append(p); met = true }
                if met || abs(cross) < 1e-9 * lu * lv { continue }
                let s = (wx * vy - wy * vx) / cross, t = (wx * uy - wy * ux) / cross
                guard s > 0, s < 1, t > 0, t < 1 else { continue }
                let p = Dot(x: e.a.x + Int((s * ux).rounded()), y: e.a.y + Int((s * uy).rounded()))
                if p != e.a, p != e.b { cuts[i].append(p) }
                if p != o.a, p != o.b { cuts[j].append(p) }
            }
        }
        var out: [Edge] = []
        for (i, e) in edges.enumerated() {
            guard !cuts[i].isEmpty else { out.append(e); continue }
            func far(_ p: Dot) -> Double { let (x, y) = (Double(p.x - e.a.x), Double(p.y - e.a.y)); return x * x + y * y }
            var was = e.a
            for p in cuts[i].sorted(by: { far($0) < far($1) }) + [e.b] where p != was { out.append(Edge(a: was, b: p, one: e.one, two: e.two)); was = p }
        }
        return out
    }
}

// As what these are written into a property list
private func numbers(_ d: CFDictionary, _ names: String...) -> [CGFloat]? {
    let all = names.compactMap { ((d as NSDictionary)[$0] as? NSNumber)?.doubleValue }
    return all.count == names.count ? all.map { CGFloat($0) } : nil
}
private func plain(_ all: KeyValuePairs<String, CGFloat>) -> CFDictionary {
    let d = NSMutableDictionary()
    for (k, v) in all { d[k] = NSNumber(value: Double(v)) }
    return d as CFDictionary
}
extension CGPoint {
    public var dictionaryRepresentation: CFDictionary { plain(["X": x, "Y": y]) }
    public init?(dictionaryRepresentation d: CFDictionary) { guard let n = numbers(d, "X", "Y") else { return nil }; self.init(x: n[0], y: n[1]) }
}
extension CGSize {
    public var dictionaryRepresentation: CFDictionary { plain(["Width": width, "Height": height]) }
    public init?(dictionaryRepresentation d: CFDictionary) { guard let n = numbers(d, "Width", "Height") else { return nil }; self.init(width: n[0], height: n[1]) }
}
extension CGRect {
    public var dictionaryRepresentation: CFDictionary { plain(["X": minX, "Y": minY, "Width": width, "Height": height]) }
    public init?(dictionaryRepresentation d: CFDictionary) { guard let n = numbers(d, "X", "Y", "Width", "Height") else { return nil }; self.init(x: n[0], y: n[1], width: n[2], height: n[3]) }
}
