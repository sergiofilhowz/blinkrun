import SwiftUI

// The way from one value to the next: straight, smooth or in steps.

extension Path {
    /// On from where it is, through all of `p`, whose first is that place. `along` is the way that the values go.
    mutating func go(_ p: [CGPoint], _ way: InterpolationMethod, along: Axis) {
        guard p.count > 1 else { return }
        switch way.own {
        case .linear: for one in p.dropFirst() { addLine(to: one) }
        case .start, .center, .end:
            for (a, b) in zip(p, p.dropFirst()) {
                let part: CGFloat = way.own == .start ? 0 : way.own == .end ? 1 : 0.5
                if along == .horizontal { let x = a.x + (b.x - a.x) * part; addLine(to: CGPoint(x: x, y: a.y)); addLine(to: CGPoint(x: x, y: b.y)) }
                else { let y = a.y + (b.y - a.y) * part; addLine(to: CGPoint(x: a.x, y: y)); addLine(to: CGPoint(x: b.x, y: y)) }
                addLine(to: b)
            }
        case .monotone: monotone(p, along)
        case .cardinal(let tension):
            let k = (1 - tension) / 6
            for i in 0..<p.count - 1 {
                let before = p[max(0, i - 1)], a = p[i], b = p[i + 1], after = p[min(p.count - 1, i + 2)]
                addCurve(to: b, control1: CGPoint(x: a.x + k * (b.x - before.x), y: a.y + k * (b.y - before.y)), control2: CGPoint(x: b.x - k * (after.x - a.x), y: b.y - k * (after.y - a.y)))
            }
        case .catmullRom(let alpha):
            func far(_ a: CGPoint, _ b: CGPoint) -> CGFloat { pow(hypot(b.x - a.x, b.y - a.y), alpha) }
            for i in 0..<p.count - 1 {
                let before = p[max(0, i - 1)], a = p[i], b = p[i + 1], after = p[min(p.count - 1, i + 2)], d1 = far(before, a), d2 = far(a, b), d3 = far(b, after)
                var (c1, c2) = (a, b)
                if d1 > 1e-9 { let m = 2 * d1 * d1 + 3 * d1 * d2 + d2 * d2, n = 3 * d1 * (d1 + d2); c1 = CGPoint(x: (a.x * m - before.x * d2 * d2 + b.x * d1 * d1) / n, y: (a.y * m - before.y * d2 * d2 + b.y * d1 * d1) / n) }
                if d3 > 1e-9 { let m = 2 * d3 * d3 + 3 * d3 * d2 + d2 * d2, n = 3 * d3 * (d3 + d2); c2 = CGPoint(x: (b.x * m + a.x * d3 * d3 - after.x * d2 * d2) / n, y: (b.y * m + a.y * d3 * d3 - after.y * d2 * d2) / n) }
                addCurve(to: b, control1: c1, control2: c2)
            }
        }
    }
    /// Smooth, and never beyond the values: as steep at each as the flatter of the two sides lets it.
    private mutating func monotone(_ p: [CGPoint], _ along: Axis) {
        let q = along == .horizontal ? p.map { ($0.x, $0.y) } : p.map { ($0.y, $0.x) }, n = q.count
        func back(_ x: CGFloat, _ y: CGFloat) -> CGPoint { along == .horizontal ? CGPoint(x: x, y: y) : CGPoint(x: y, y: x) }
        func rise(_ i: Int) -> CGFloat { let h = q[i + 1].0 - q[i].0; return h == 0 ? 0 : (q[i + 1].1 - q[i].1) / h }
        var slopes = [CGFloat](repeating: 0, count: n)
        for i in 1..<max(1, n - 1) {
            let (h0, h1, s0, s1) = (q[i].0 - q[i - 1].0, q[i + 1].0 - q[i].0, rise(i - 1), rise(i)), mean = (s0 * h1 + s1 * h0) / (h0 + h1)
            slopes[i] = ((s0 < 0 ? -1 : 1) + (s1 < 0 ? -1 : 1)) * min(abs(s0), abs(s1), 0.5 * abs(mean))
            if !slopes[i].isFinite { slopes[i] = 0 }
        }
        if n == 2 { slopes = [rise(0), rise(0)] } else { slopes[0] = (3 * rise(0) - slopes[1]) / 2; slopes[n - 1] = (3 * rise(n - 2) - slopes[n - 2]) / 2 }
        for i in 0..<n - 1 {
            let h = (q[i + 1].0 - q[i].0) / 3
            addCurve(to: back(q[i + 1].0, q[i + 1].1), control1: back(q[i].0 + h, q[i].1 + h * slopes[i]), control2: back(q[i + 1].0 - h, q[i + 1].1 - h * slopes[i + 1]))
        }
    }
}
