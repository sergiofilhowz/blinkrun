import CoreGraphics

// Text around shapes: a shape as straight edges, and the parts of a row that no shape is in. As Apple's simulator does it, in both of
// its text systems.

nonisolated struct Obstacle {
    private var edges: [(a: CGPoint, b: CGPoint)] = []
    private let evenOdd: Bool
    /// The lower end of one that is a whole rectangle; text goes on right under it.
    let floor: CGFloat?

    init(_ path: CGPath, evenOdd: Bool) {
        self.evenOdd = evenOdd
        var box = CGRect.zero
        floor = path.isRect(&box) ? box.maxY : nil
        for part in path.flat(pieces: 8, ofQuads: 16) {
            for (a, b) in zip(part, part.dropFirst() + [part[0]]) where a.y != b.y { edges.append((a, b)) }
        }
    }

    /// Adds from where to where the shape is between two heights.
    func add(_ top: CGFloat, _ bottom: CGFloat, to out: inout [(CGFloat, CGFloat)]) {
        var levels = [top, bottom]
        for e in edges { for y in [e.a.y, e.b.y] where y > top && y < bottom { levels.append(y) } }
        levels.sort()
        for (y0, y1) in zip(levels, levels.dropFirst()) where y1 > y0 {
            // Between two of them each edge goes all the way or isn't there.
            let middle = (y0 + y1) / 2
            func x(_ e: (a: CGPoint, b: CGPoint), _ y: CGFloat) -> CGFloat { e.a.x + (e.b.x - e.a.x) * (y - e.a.y) / (e.b.y - e.a.y) }
            let here = edges.filter { min($0.a.y, $0.b.y) < middle && max($0.a.y, $0.b.y) > middle }.sorted { x($0, middle) < x($1, middle) }
            var inside = 0, from: CGFloat = 0
            for e in here {
                let was = inside, left = min(x(e, y0), x(e, y1)), right = max(x(e, y0), x(e, y1))
                inside = evenOdd ? 1 - inside : inside + (e.b.y > e.a.y ? 1 : -1)
                if was == 0 { from = left } else if inside == 0 { out.append((from, right)) }
            }
        }
    }
}

extension NSTextContainer {
    /// No text begins a row, or stands between two shapes, where less than this is free; at the end of a row any room will do.
    private static let least: CGFloat = 15

    /// The spaces of a row that is at so much from the top, or of the first one under it that has some.
    func around(_ shapes: [Obstacle], _ from: CGFloat, _ height: CGFloat, _ width: CGFloat) -> (top: CGFloat, spaces: [TextLines.Space]) {
        var top = from
        for _ in 0..<100_000 {
            var taken: [(CGFloat, CGFloat)] = [], floor = CGFloat.infinity
            for s in shapes { let n = taken.count; s.add(top, top + height, to: &taken); if taken.count > n { floor = min(floor, s.floor ?? top + 5) } }
            if taken.isEmpty { return (top, [.init(from: 0, to: width)]) }
            taken.sort { $0.0 < $1.0 }
            var out: [TextLines.Space] = [], at: CGFloat = 0
            for (a, b) in taken { if min(a, width) - at >= Self.least { out.append(.init(from: at, to: min(a, width))) }; at = max(at, b) }
            if width - at >= Self.least || !out.isEmpty && width > at { out.append(.init(from: at, to: width)) }
            if !out.isEmpty { return (top, out) }
            top = max(floor, top + 0.5)
        }
        return (top, [.init(from: 0, to: width)])
    }
}
