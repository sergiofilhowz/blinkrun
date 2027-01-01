import CoreGraphics

// What is soft, and what gets sharper by taking away what is soft.

extension CIImage {
    /// Numbers for the px around one, the same on both sides, across and then up.
    private static func passed(_ s: Piece, _ b: Box, _ n: [Float]) -> Piece {
        let r = n.count - 1, mid = Piece(Box(x0: b.x0, y0: s.box.y0, x1: b.x1, y1: s.box.y1)), o = Piece(b), w = b.width
        for y in s.box.y0..<s.box.y1 {
            let t = mid.row(y), f = s.row(y) - s.box.x0
            for d in -r...r { let k = n[abs(d)], a = max(b.x0, s.box.x0 - d), z = min(b.x1, s.box.x1 - d); if a < z { let t = t - b.x0, f = f + d; for x in a..<z { t[x] += f[x] * k } } }
        }
        for y in b.y0..<b.y1 { let t = o.row(y); for d in -r...r where y + d >= mid.box.y0 && y + d < mid.box.y1 { let k = n[abs(d)], f = mid.row(y + d); for x in 0..<w { t[x] += f[x] * k } } }
        return o
    }
    /// How much of a bell lies over each px.
    private static func bell(_ s: Float, _ r: Int) -> [Float] {
        let w = s * 1.4142135, n: [Float] = (0...r).map { erf((Float($0) + 0.5) / w) - erf((Float($0) - 0.5) / w) }, sum = n.dropFirst().reduce(n[0]) { $0 + 2 * $1 }
        return n.map { $0 / sum }
    }
    func blurred(_ s: Float) -> CIImage {
        guard s > 0.001 else { return self }
        let r = Int((3 * s).rounded(.up))
        return CIImage(box.more(r), [self], reach: r) { b, k in
            // A wide one is as good on fewer px: those are mixed in between afterwards, and both make it wider.
            var f = 1
            while s / Float(2 * f) >= 5 { f *= 2 }
            let need = b.more(r + f).cut(self.box)
            if need.isEmpty { return Piece(b) }
            if f == 1 { return Self.passed(k.paint(self, b.more(r).cut(self.box)), b, Self.bell(s, r)) }
            func down(_ v: Int) -> Int { Int((Double(v) / Double(f)).rounded(.down)) }
            let few = Piece(Box(x0: down(need.x0), y0: down(need.y0), x1: down(need.x1 - 1) + 1, y1: down(need.y1 - 1) + 1)), one = 1 / Float(f * f)
            // In strips, so that the whole large picture needn't be there at once.
            for y in few.box.y0..<few.box.y1 {
                let p = k.paint(self, Box(x0: need.x0, y0: max(need.y0, y * f), x1: need.x1, y1: min(need.y1, (y + 1) * f))), t = few.row(y) - few.box.x0
                for q in p.box.y0..<p.box.y1 { let l = p.row(q) - need.x0; for x in need.x0..<need.x1 { t[down(x)] += l[x] * one } }
            }
            let t = (s * s - Float(f * f - 1) / 4).squareRoot() / Float(f), soft = Self.passed(few, Box(x0: down(b.x0) - 1, y0: down(b.y0) - 1, x1: down(b.x1) + 2, y1: down(b.y1) + 2), Self.bell(t, Int((3 * s / Float(f)).rounded(.up))))
            let o = Piece(b)
            for y in b.y0..<b.y1 { let t = o.row(y); for x in 0..<o.width { t[x] = soft.at(Two(Float(b.x0 + x) + 0.5, Float(y) + 0.5) / Float(f)) } }
            return o
        }
    }
    /// The same on all sides as far as `half` says for each row away from the middle.
    func averaged(_ half: [Float]) -> CIImage {
        let r = half.count - 1, sum = (-r...r).reduce(Float(0)) { $0 + max(0, 2 * half[abs($1)]) }
        return CIImage(box.more(r), [self], reach: r) { b, k in
            let s = k.paint(self, b.more(r + 1, r)), o = Piece(b), w = s.width
            var added = [Four](repeating: Four(), count: w + 1)
            for y in s.box.y0..<s.box.y1 {
                let f = s.row(y)
                added.withUnsafeMutableBufferPointer { a in
                    for x in 0..<w { a[x + 1] = a[x] + f[x] }
                    for d in -r...r where y - d >= b.y0 && y - d < b.y1 {
                        let h = half[abs(d)]
                        guard h > 0 else { continue }
                        // From one place between px to another.
                        let t = o.row(y - d), whole = Int(h - 0.5), part = h - 0.5 - Float(whole), c = r + 1
                        for x in 0..<o.width { let m = x + c; t[x] += h < 0.5 ? f[m] * 2 * h : a[m + whole + 1] - a[m - whole] + (f[m + whole + 1] + f[m - whole - 1]) * part }
                    }
                }
            }
            for i in 0..<o.count { o.px[i] /= sum }
            return o
        }
    }
    /// For each px the most or the least of those around it.
    func most(_ half: [Int], _ out: Box, _ f: @escaping (Four, Four) -> Four) -> CIImage {
        let r = half.count - 1, side = half.max() ?? 0
        return CIImage(out, [self], reach: r) { b, k in
            let s = k.paint(self, b.more(side, r)), o = Piece(b)
            for y in b.y0..<b.y1 { let t = o.row(y); for x in 0..<o.width { t[x] = s[b.x0 + x, y]; for d in -r...r where half[abs(d)] >= 0 { let l = s.row(y + d) + side + x; for e in -half[abs(d)]...half[abs(d)] { t[x] = f(t[x], l[e]) } } } }
            return o
        }
    }
}
private func disc(_ g: Given) -> CIImage {
    let r = g.number("Radius"), n = Int((r - 0.5).rounded(.up))
    guard r > 0 else { return g.image }
    // Half of how wide the disc is, on average over the height of a row.
    func wide(_ y: Float) -> Float { (0..<16).reduce(Float(0)) { let v = y + (Float($1) + 0.5) / 16 - 0.5; return $0 + max(0, r * r - v * v).squareRoot() } / 16 }
    return g.image.averaged((0...n).map { wide(Float($0)) })
}
/// Of whole px, and a larger one a little rounder than a circle.
private func round(_ r: Float) -> [Int] { let n = max(0, Int(r)), all = n * n + (n > 4 ? n : 0); return (0...n).map { min(n > 4 && $0 > 1 ? n - 1 : n, Int(Float(max(0, all - $0 * $0)).squareRoot())) } }
/// What is different from its surroundings more so.
private func sharper(_ g: Given, _ n: Float, _ f: @escaping (Four, Four) -> Four) -> CIImage { g.image.joined(g.image.clampedToExtent().blurred(g.number("Radius")), to: g.image.box) { f($0, $0 + ($0 - $1) * n) } }

let blurs: [String: Maker] = [
    "GaussianBlur": { $0.image.blurred($0.number("Radius")) },
    "BoxBlur": { g in
        // Over an odd number of px, in squares.
        let n = (Int(g.number("Radius")) - 1) / 2
        return n < 1 ? g.image : g.image.averaged([Float](repeating: Float(n) + 0.5, count: n + 1))
    },
    "DiscBlur": { disc($0) },
    "BokehBlur": { g in
        if g.number("RingAmount") != 0 { unready("the bright ring of CIBokehBlur") }
        return disc(g)
    },
    "ZoomBlur": { g in
        // The mean of what lies on the way to the middle.
        let c = g.point("Center"), n = g.number("Amount") * 0.02, b = g.image.box, grown = CGFloat(exp(max(0, n)))
        guard n != 0, !b.isEndless else { return g.image }
        func out(_ v: Int, _ m: Float) -> CGFloat { CGFloat(m) + (CGFloat(v) - CGFloat(m)) * grown }
        let (x0, y0, x1, y1) = (out(b.x0, c.x), out(b.y0, c.y), out(b.x1, c.x), out(b.y1, c.y))
        return CIImage(b.with(Box(CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0))), [g.image]) { part, k in
            let p = Piece(part), look = k.look(g.image, b)
            for y in part.y0..<part.y1 { let t = p.row(y); for x in 0..<p.width {
                let d = Two(Float(part.x0 + x) + 0.5, Float(y) + 0.5) - c, many = min(48, max(2, Int((d.x * d.x + d.y * d.y).squareRoot() * abs(n)) + 1))
                var s = Four()
                for i in 0..<many { s += look(c + d * exp(-n * (Float(i) + 0.5) / Float(many))) }
                t[x] = s / Float(many)
            } }
            return p
        }
    },
    "MotionBlur": { g in
        let i = g.image, s = g.number("Radius"), a = g.number("Angle"), r = Int((3 * s).rounded(.up)), way = Two(cos(a), sin(a))
        guard s > 0.001 else { return i }
        let n = (-r...r).map { exp(-Float($0 * $0) / (2 * s * s)) }, sum = n.reduce(0, +), x = Int((3 * s * abs(way.x) - 0.001).rounded(.up)), y = Int((3 * s * abs(way.y) - 0.001).rounded(.up))
        return CIImage(i.box.more(x, y), [i], reach: y + 1) { b, k in
            let look = k.look(i, b.more(x + 1, y + 1)), o = Piece(b)
            for q in b.y0..<b.y1 { let t = o.row(q); for p in 0..<o.width { let at = Two(Float(b.x0 + p) + 0.5, Float(q) + 0.5); for d in -r...r { t[p] += look(at + way * Float(d)) * n[d + r] }; t[p] /= sum } }
            return o
        }
    },
    "UnsharpMask": { sharper($0, $0.number("Intensity")) { $1.w > 1 ? $1 / $1.w : $1 } },
    "SharpenLuminance": { sharper($0, $0.number("Sharpness")) { var o = $1; o.w = $0.w; return o } },
    "Bloom": { g in let n = g.number("Intensity"), r = g.number("Radius"); return g.image.joined(g.image.blurred(r), to: g.image.box.more(Int((3 * r).rounded(.up)))) { mix($0, pointwiseMax($0, $1), n) } },
    "Gloom": { g in let n = g.number("Intensity"), r = g.number("Radius"); return g.image.joined(g.image.blurred(r), to: g.image.box.more(Int((3 * r).rounded(.up)))) { mix($0, pointwiseMin($0, $1), n) } },
    "MedianFilter": { g in
        let i = g.image
        return CIImage(i.box, [i], reach: 1) { b, k in
            let s = k.paint(i, b.more(1)), o = Piece(b)
            for y in b.y0..<b.y1 {
                let t = o.row(y)
                for x in 0..<o.width {
                    var n: [Four] = []
                    for d in -1...1 { let l = s.row(y + d) + x; n += [l[0], l[1], l[2]] }
                    // The middle one of nine, for each colour: sorted far enough.
                    for a in 0..<5 { for c in a + 1..<9 { let low = pointwiseMin(n[a], n[c]); n[c] = pointwiseMax(n[a], n[c]); n[a] = low } }
                    t[x] = n[4]
                }
            }
            return o
        }
    },
    "MorphologyMaximum": { g in g.image.most(round(g.number("Radius")), g.image.box.more(Int(g.number("Radius")))) { pointwiseMax($0, $1) } },
    "MorphologyMinimum": { g in g.image.most(round(g.number("Radius")), g.image.box.more(-Int(g.number("Radius")))) { pointwiseMin($0, $1) } },
    "MorphologyGradient": { g in
        let r = round(g.number("Radius"))
        return g.image.most(r, g.image.box) { pointwiseMax($0, $1) }.joined(g.image.most(r, g.image.box) { pointwiseMin($0, $1) }) { var o = $0 - $1; o.w = $0.w; return o }
    },
    "MorphologyRectangleMaximum": { g in let w = Int(g.number("Width")) / 2, h = Int(g.number("Height")) / 2; return g.image.most([Int](repeating: w, count: h + 1), g.image.box.more(w, h)) { pointwiseMax($0, $1) } },
    "MorphologyRectangleMinimum": { g in let w = Int(g.number("Width")) / 2, h = Int(g.number("Height")) / 2; return g.image.most([Int](repeating: w, count: h + 1), g.image.box.more(-w, -h)) { pointwiseMin($0, $1) } },
]
