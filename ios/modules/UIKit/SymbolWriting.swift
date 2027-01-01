@_spi(Modules) import CoreGraphics

// How the lines of a symbol are written, as a hand would: a part of each from where it begins.

extension CGPath {
    nonisolated var isRound: Bool { let b = boundingBoxOfPath; return isClosed && b.width > 0 && abs(b.width - b.height) < 0.02 * b.width && steps.allSatisfy { if case .line = $0 { false } else { true } } }
    /// Each line of it by itself
    private nonisolated var lines: [CGPath] {
        var out: [CGMutablePath] = []
        for s in steps {
            switch s {
            case .move(let p): out.append(CGMutablePath()); out.last!.move(to: p)
            case .line(let p): out.last?.addLine(to: p)
            case .quad(let p, let c): out.last?.addQuadCurve(to: p, control: c)
            case .curve(let c, let d, let p): out.last?.addCurve(to: p, control1: c, control2: d)
            case .close: out.last?.closeSubpath()
            }
        }
        return out.filter { $0.steps.count > 1 }
    }
    /// The points that it goes through, and those that pull at it
    private nonisolated var all: [CGPoint] { steps.flatMap { s -> [CGPoint] in switch s { case .move(let p), .line(let p): [p]; case .quad(let p, let c): [c, p]; case .curve(let c, let d, let p): [c, d, p]; case .close: [] } } }
    /// One line from its end to where it begins
    private nonisolated var backwards: CGPath {
        let out = CGMutablePath()
        var at: [CGPoint] = [], from = CGPoint.zero
        for s in steps {
            at.append(from)
            switch s { case .move(let p), .line(let p), .quad(let p, _), .curve(_, _, let p): from = p; case .close: break }
        }
        out.move(to: from)
        for (s, p) in zip(steps, at).reversed() {
            switch s { case .line: out.addLine(to: p); case .quad(_, let c): out.addQuadCurve(to: p, control: c); case .curve(let c, let d, _): out.addCurve(to: p, control1: d, control2: c); case .move, .close: break }
        }
        return out
    }
    /// What is written of it from `a` to `b` of its length. A wave goes from its middle to both of its ends; a straight stroke may go past its own; what bends goes clockwise, and a ring from the top; and the head of an arrow goes with the tip of its shaft.
    nonisolated func written(_ a: CGFloat, _ b: CGFloat, isWave: Bool, line: CGFloat) -> CGPath {
        let out = CGMutablePath()
        if isWave {
            if a <= 0 { return part(from: 0.5 - b / 2, to: 0.5 + b / 2) }
            out.addPath(part(from: 0.5 - b / 2, to: 0.5 - a / 2)); out.addPath(part(from: 0.5 + a / 2, to: 0.5 + b / 2))
            return out
        }
        if isRound {
            let r = boundingBoxOfPath
            out.addArc(center: CGPoint(x: r.midX, y: r.midY), radius: r.width / 2, startAngle: (2 * a - 0.5) * .pi, endAngle: (2 * min(1, b) - 0.5) * .pi, clockwise: false)
            return out
        }
        if b > 1, steps.count == 2 { let p = all[0], q = all[1]; out.move(to: p); out.addLine(to: CGPoint(x: p.x + (q.x - p.x) * b, y: p.y + (q.y - p.y) * b)); return out }
        func near(_ p: CGPoint, _ q: CGPoint) -> Bool { hypot(p.x - q.x, p.y - q.y) < 1.2 * line }
        let each = lines, points = each.map(\.all)
        // Two lines that meet at the end of another one are its head.
        func heads(_ p: CGPoint, _ own: Int) -> [Int] { each.indices.filter { $0 != own && points[$0].count == 3 && each[$0].steps.count == 3 && near(points[$0][1], p) } }
        let tips = Set(each.indices.flatMap { i in heads(points[i].first!, i) + heads(points[i].last!, i) }), shafts = each.indices.filter { !tips.contains($0) }
        let long = shafts.map { each[$0].length }, whole = long.reduce(0, +)
        guard whole > 0 else { return part(from: a, to: b) }
        var at: CGFloat = 0
        for (i, l) in zip(shafts, long) {
            let from = max(0, (a * whole - at) / l), to = min(1, (b * whole - at) / l)
            at += l
            guard from < to else { continue }
            let p = points[i], first = heads(p.first!, i), last = heads(p.last!, i)
            let turn = zip(p, p.dropFirst() + p.prefix(1)).reduce(0) { $0 + $1.0.x * $1.1.y - $1.1.x * $1.0.y }
            let one = each[i].isClosed || (last.isEmpty && first.isEmpty ? turn >= 0 : !last.isEmpty) ? each[i] : each[i].backwards
            let some = one.part(from: from, to: to)
            out.addPath(some)
            for (h, e) in first.map({ ($0, p.first!) }) + last.map({ ($0, p.last!) }) {
                // It is as large as there is room for it, and stays at the tip.
                let s = min(1, 1.6 * (to - from)), q = near(e, one.all.last!) ? some.all.last! : some.all.first!
                out.addPath(each[h], transform: CGAffineTransform(translationX: q.x, y: q.y).scaledBy(x: s, y: s).translatedBy(x: -e.x, y: -e.y))
            }
        }
        return out
    }
    /// How long it is to write
    nonisolated var writes: CGFloat { lines.map(\.length).max() ?? 0 }
}
