import CoreGraphics

// Pictures bent, turned, cut, repeated and laid out in cells, and those that are made out of nothing.

private func around(_ i: CIImage, _ c: Two, _ r: Float) -> Box { i.box == .none ? .none : i.box.with(Box(CGRect(x: CGFloat(c.x - r), y: CGFloat(c.y - r), width: CGFloat(2 * r), height: CGFloat(2 * r)))) }
private func spun(_ v: Two, _ a: Float) -> Two { let c = cos(a), s = sin(a); return Two(v.x * c - v.y * s, v.x * s + v.y * c) }
/// What takes the corners of a rectangle to four points, or back from there.
private func seen(_ from: [Two], _ to: [Two]) -> (Two) -> Two {
    var m: [[Double]] = []
    for (p, q) in zip(from, to) {
        let (x, y, u, v) = (Double(p.x), Double(p.y), Double(q.x), Double(q.y))
        m.append([x, y, 1, 0, 0, 0, -u * x, -u * y, u])
        m.append([0, 0, 0, x, y, 1, -v * x, -v * y, v])
    }
    for i in 0..<8 {
        let k = (i..<8).max { abs(m[$0][i]) < abs(m[$1][i]) }!
        m.swapAt(i, k)
        let d = m[i][i] == 0 ? 1e-12 : m[i][i]
        for j in 0..<9 { m[i][j] /= d }
        for r in 0..<8 where r != i { let f = m[r][i]; if f != 0 { for j in i..<9 { m[r][j] -= f * m[i][j] } } }
    }
    let h = m.map { Float($0[8]) }
    return { p in let w = h[6] * p.x + h[7] * p.y + 1; return Two((h[0] * p.x + h[1] * p.y + h[2]) / w, (h[3] * p.x + h[4] * p.y + h[5]) / w) }
}
/// Drawn in space: the picture, or a part of it, with its corners at the four points.
private func leaning(_ g: Given, _ part: Box) -> CIImage? {
    let to = ["TopLeft", "TopRight", "BottomLeft", "BottomRight"].map(g.point), x = to.map { CGFloat($0.x) }, y = to.map { CGFloat($0.y) }
    guard !part.isEmpty, !part.isEndless else { return CIImage() }
    let (l, b, r, t) = (Float(part.x0), Float(part.y0), Float(part.x1), Float(part.y1))
    return g.image.cropped(to: part.rect).warped(to: Box(CGRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!)), seen(to, [Two(l, t), Two(r, t), Two(l, b), Two(r, b)]))
}
/// Made anew with other px, each of several as a wave that dies away after two of them, or after three where it gets smaller.
private func resized(_ i: CIImage, _ sx: Double, _ sy: Double, _ wave: @escaping (Double, Double) -> Double, _ reach: (Double) -> Double) -> CIImage {
    guard !i.box.isEndless, sx > 0, sy > 0 else { return i.transformed(by: CGAffineTransform(scaleX: sx, y: sy)) }
    let out = Box(i.extent.applying(CGAffineTransform(scaleX: sx, y: sy))), rx = reach(sx), ry = reach(sy)
    func parts(_ at: Int, _ s: Double, _ r: Double) -> [(Int, Float)] {
        let k = max(1, 1 / s), c = (Double(at) + 0.5) / s - 0.5, all = (Int((c - r * k).rounded(.down)) + 1...Int((c + r * k).rounded(.down))).map { ($0, wave((Double($0) - c) / k, r)) }, sum = all.reduce(0) { $0 + $1.1 }
        return all.map { ($0.0, Float($0.1 / sum)) }
    }
    return CIImage(out, [i], reach: Int(3 * max(1, 1 / sy)) + 1) { b, k in
        let px = (b.x0..<b.x1).map { parts($0, sx, rx) }, py = (b.y0..<b.y1).map { parts($0, sy, ry) }, o = Piece(b)
        guard let l = px.first?.first?.0, let r = px.last?.last?.0, let d = py.first?.first?.0, let u = py.last?.last?.0 else { return o }
        let need = Box(x0: l, y0: d, x1: r + 1, y1: u + 1).cut(i.box), s = k.paint(i, need), mid = Piece(Box(x0: b.x0, y0: need.y0, x1: b.x1, y1: need.y1))
        for y in need.y0..<need.y1 { let f = s.row(y), t = mid.row(y); for x in 0..<o.width { var a = Four(); for (j, w) in px[x] where j >= need.x0 && j < need.x1 { a += f[j - need.x0] * w }; t[x] = a } }
        for y in b.y0..<b.y1 { let t = o.row(y); for (j, w) in py[y - b.y0] where j >= need.y0 && j < need.y1 { let f = mid.row(j); for x in 0..<o.width { t[x] += f[x] * w } } }
        return o
    }
}
/// Every px as the one in the middle of its cell.
private func cells(_ i: CIImage, _ more: Int, _ middle: @escaping (Two) -> Two) -> CIImage { i.warped(to: i.box.more(more), middle) }
/// Somewhere in a cell, always the same place.
private func stray(_ x: Int, _ y: Int) -> Two {
    var h = UInt32(truncatingIfNeeded: x &* 374_761_393 &+ y &* 668_265_263)
    h = (h ^ (h >> 13)) &* 1_274_126_177
    h ^= h >> 16
    return Two(Float(h & 0xFFFF), Float(h >> 16)) / 65_535 - 0.5
}
/// Each px out of those around it, by numbers in rows from the top.
private func weighed(_ g: Given, _ w: Int, _ h: Int, opaque: Bool = false) -> CIImage {
    let v = g.vector("Weights"), bias = g.number("Bias"), i = g.image
    let all = (0..<w * h).map { (x: $0 % w - w / 2, y: h / 2 - $0 / w, n: Float(v.value(at: $0))) }.filter { $0.n != 0 }
    return CIImage(all.allSatisfy { $0.x == 0 && $0.y == 0 } ? i.box : i.box.more(w / 2, h / 2), [i], reach: h / 2) { b, k in
        let s = k.paint(i, b.more(w / 2, h / 2)), o = Piece(b)
        for y in b.y0..<b.y1 { let t = o.row(y); for (dx, dy, n) in all { let f = s.row(y + dy) + b.x0 - s.box.x0 + dx; for x in 0..<o.width { t[x] += f[x] * n } }; for x in 0..<o.width { if opaque { t[x] += bias; t[x].w = f0(s, b.x0 + x, y) } else { t[x] += bias } } }
        return o
    }
    func f0(_ s: Piece, _ x: Int, _ y: Int) -> Float { s[x, y].w }
}

let shapes: [String: Maker] = [
    "AffineTransform": { g in g.image.transformed(by: g.f.turn("inputTransform")) },
    "AffineClamp": { g in g.image.clampedToExtent().transformed(by: g.f.turn("inputTransform")) },
    "Clamp": { g in g.image.clamped(to: g.vector("Extent").cgRectValue) },
    "Crop": { g in g.image.cropped(to: g.vector("Rectangle").cgRectValue) },
    "SampleNearest": { g in g.image.samplingNearest() },
    "AffineTile": { g in
        let i = g.image, b = i.box, t = g.f.turn("inputTransform").inverted()
        guard !b.isEmpty, !b.isEndless else { return i }
        // One more px at the far sides, so that the edges meet.
        let round = CIImage(b.more(1), [i], reach: Box.far) { c, k in let p = k.paint(i, b), o = Piece(c); for y in c.y0..<c.y1 { for x in c.x0..<c.x1 { o.row(y)[x - c.x0] = p[b.x0 + (x - b.x0 + b.width) % b.width, b.y0 + (y - b.y0 + b.height) % b.height] } }; return o }
        let (w, h, x0, y0) = (Float(b.width), Float(b.height), Float(b.x0), Float(b.y0))
        return round.warped(to: .all) { p in let q = CGPoint(x: CGFloat(p.x), y: CGFloat(p.y)).applying(t), x = Float(q.x) - x0, y = Float(q.y) - y0; return Two(x - (x / w).rounded(.down) * w + x0, y - (y / h).rounded(.down) * h + y0) }
    },
    "StraightenFilter": { g in
        // As much larger as it takes for no corner to be bare.
        let i = g.image, a = g.number("Angle"), e = i.box, w = Float(e.width), h = Float(e.height), c = Two(Float(e.x0) + w / 2, Float(e.y0) + h / 2), k = cos(a) + abs(sin(a)) * max(w / h, h / w)
        return i.clampedToExtent().warped(to: e) { c + spun(($0 - c) / k, -a) }
    },
    "PerspectiveTransform": { g in leaning(g, g.image.box) },
    "PerspectiveTransformWithExtent": { g in leaning(g, Box(g.vector("Extent").cgRectValue)) },
    "PerspectiveCorrection": { g in
        let b = g.image.box, from = ["BottomLeft", "BottomRight", "TopRight", "TopLeft"].map(g.point)
        guard !b.isEndless, !b.isEmpty else { return g.image }
        // How long the sides of the sheet are, which are seen shorter where they are farther, as a camera has it that sees about 37 degrees to each side of the middle.
        let c = Two(Float(b.x0 + b.x1), Float(b.y0 + b.y1)) / 2, eye = 0.75 * Float(b.width * b.width + b.height * b.height).squareRoot(), p = from.map { $0 - c }
        let d1 = p[1] - p[2], d2 = p[3] - p[2], d3 = p[0] - p[1] + p[2] - p[3], det = d1.x * d2.y - d2.x * d1.y
        guard abs(det) > 1e-4 else { return CIImage() }
        let far = Two(d3.x * d2.y - d2.x * d3.y, d1.x * d3.y - d3.x * d1.y) / det, u = p[1] - p[0] + p[1] * far.x, v = p[3] - p[0] + p[3] * far.y
        let near = min(1, 1 + far.x, 1 + far.y, 1 + far.x + far.y)
        guard near > 1e-3 else { return CIImage() }
        var w = (u.x * u.x + u.y * u.y + far.x * far.x * eye * eye).squareRoot() / near, h = (v.x * v.x + v.y * v.y + far.y * far.y * eye * eye).squareRoot() / near
        let much = w * h / (1.21 * Float(b.width) * Float(b.height))
        if much > 1 { w /= much.squareRoot(); h /= much.squareRoot() }
        (w, h) = (max(1, w.rounded()), max(1, h.rounded()))
        let flat = [Two(0, 0), Two(w, 0), Two(w, h), Two(0, h)], at = seen(flat, from)
        if g.f.number("inputCrop") != 0 { return g.image.warped(to: Box(CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h))), at) }
        let back = seen(from, flat), ends = [Two(Float(b.x0), Float(b.y0)), Two(Float(b.x1), Float(b.y0)), Two(Float(b.x0), Float(b.y1)), Two(Float(b.x1), Float(b.y1))].map(back), x = ends.map { CGFloat($0.x) }, y = ends.map { CGFloat($0.y) }
        return g.image.warped(to: Box(CGRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!)), at)
    },
    "LanczosScaleTransform": { g in
        let s = Double(g.number("Scale")), a = Double(g.number("AspectRatio"))
        return resized(g.image, s * a, s, { t, r in t == 0 ? 1 : abs(t) >= r ? 0 : r * sin(.pi * t) * sin(.pi * t / r) / (.pi * .pi * t * t) }) { $0 < 1 ? 3 : 2 }
    },
    "BicubicScaleTransform": { g in
        let s = Double(g.number("Scale")), a = Double(g.number("AspectRatio")), b = Double(g.number("ParameterB")), c = Double(g.number("ParameterC"))
        return resized(g.image, s * a, s, { t, _ in let x = abs(t); return x < 1 ? ((12 - 9 * b - 6 * c) * x * x * x + (-18 + 12 * b + 6 * c) * x * x + 6 - 2 * b) / 6 : x < 2 ? ((-b - 6 * c) * x * x * x + (6 * b + 30 * c) * x * x + (-12 * b - 48 * c) * x + 8 * b + 24 * c) / 6 : 0 }) { _ in 2 }
    },

    "BumpDistortion": { g in let c = g.point("Center"), r = g.number("Radius"), s = g.number("Scale"); return g.image.warped(to: around(g.image, c, r)) { let d = $0 - c; return c + d * (1 - s * (1 - smooth(d.length / r))) } },
    "BumpDistortionLinear": { g in
        let c = g.point("Center"), r = g.number("Radius"), s = g.number("Scale"), a = g.number("Angle"), n = Two(-sin(a), cos(a))
        return g.image.warped(to: g.image.box) { let d = $0 - c, up = d.x * n.x + d.y * n.y; return c + d - n * (up * s * (1 - smooth(abs(up) / r))) }
    },
    "PinchDistortion": { g in
        let c = g.point("Center"), r = g.number("Radius"), s = g.number("Scale"), b = g.image.box
        func at(_ d: Float) -> Float { d <= 0 ? 1 : 1 + s * ((r / d).squareRoot() - 1) }
        // Where the corner farthest away comes to lie says how large it gets.
        let far = [(b.x0, b.y0), (b.x1, b.y0), (b.x0, b.y1), (b.x1, b.y1)].map { (Two(Float($0.0), Float($0.1)) - c).length }.max() ?? 0
        var (lo, hi) = (Float(0), max(r, far) * 8)
        for _ in 0..<40 { let m = (lo + hi) / 2; if m * at(m) < far { lo = m } else { hi = m } }
        let k = CGFloat(far > 0 ? hi / far : 1), t = CGAffineTransform(translationX: CGFloat(-c.x), y: CGFloat(-c.y)).concatenating(CGAffineTransform(scaleX: k, y: k)).concatenating(CGAffineTransform(translationX: CGFloat(c.x), y: CGFloat(c.y)))
        return g.image.warped(to: Box(g.image.extent.applying(t))) { let d = $0 - c; return c + d * at(d.length) }
    },
    "TwirlDistortion": { g in let c = g.point("Center"), r = g.number("Radius"), a = g.number("Angle"); return g.image.warped(to: around(g.image, c, r)) { let d = $0 - c, l = d.length; return l >= r ? $0 : c + spun(d, -a * (1 - smooth(l / r))) } },
    "VortexDistortion": { g in let c = g.point("Center"), r = g.number("Radius"), a = g.number("Angle"); return g.image.warped(to: around(g.image, c, r)) { let d = $0 - c, l = d.length, f = 1 - l / r; return l >= r || l == 0 ? $0 : c + spun(d, -a / l * f * f) } },
    "CircleSplashDistortion": { g in let c = g.point("Center"), r = g.number("Radius"); return g.image.warped(to: .all) { let d = $0 - c, l = d.length; return l <= r ? $0 : c + d * (r / l) } },

    "Pixellate": { g in let c = g.point("Center"), s = max(1, g.number("Scale")); return cells(g.image, Int(s / 2)) { (($0 - c) / s).rounded(.down) * s + c + s / 2 } },
    "HexagonalPixellate": { g in
        let c = g.point("Center"), s = max(1, g.number("Scale")), h = s * 0.8660254
        let i = g.image
        return CIImage(i.box.more(Int(s)), [i]) { b, k in
            let o = Piece(b), look = k.look(i, i.box.isEndless ? b.more(Int(2 * s)) : i.box)
            for y in b.y0..<b.y1 { let t = o.row(y); for x in 0..<o.width {
                let d = Two(Float(b.x0 + x), Float(y)) + 0.5 - c, n = (d.y / h).rounded(.down)
                var near = (Two(), Float.infinity), others: [(Two, Float)] = []
                for j in [n, n + 1] {
                    let o = j.truncatingRemainder(dividingBy: 2) == 0 ? 0 : s / 2, q = ((d.x - o) / s).rounded(.down)
                    for i in [q, q + 1] { let m = Two(i * s + o, j * h), e = d - m, l = e.x * e.x + e.y * e.y; if l < near.1 { others.append(near); near = (m, l) } else { others.append((m, l)) } }
                }
                // Where cells meet a px is a part of each.
                var sum = look(c + near.0), all = Float(1)
                for (m, l) in others where l < .infinity { let w = 0.5 - (l - near.1) / (2 * (m - near.0).length); if w > 0 { sum += look(c + m) * w; all += w } }
                t[x] = sum / all
            } }
            return o
        }
    },
    // The crystals are as large as Apple's, but don't lie where they do: that is a matter of chance.
    "Crystallize": { g in
        let c = g.point("Center"), r = max(1, g.number("Radius"))
        return cells(g.image, Int((1.5 * r).rounded(.up))) { p in
            let d = (p - c) / r, x = Int(d.x.rounded()), y = Int(d.y.rounded())
            var best = Two(), far = Float.infinity
            for j in y - 1...y + 1 { for i in x - 1...x + 1 { let m = Two(Float(i), Float(j)) + stray(i, j) * 0.8, l = (d - m).length; if l < far { (best, far) = (m, l) } } }
            return c + best * r
        }
    },
    "Edges": { g in
        let i = g.image, n = g.number("Intensity")
        return CIImage(i.box, [i], reach: 1) { b, k in
            let s = k.paint(i, b.more(1)), o = Piece(b)
            for y in b.y0..<b.y1 {
                let at = b.x0 - s.box.x0, a = s.row(y) + at, d = s.row(y - 1) + at, t = o.row(y)
                for x in 0..<o.width { let u = a[x] - d[x + 1], v = a[x + 1] - d[x]; t[x] = (u * u + v * v) * n; t[x].w = a[x].w }
            }
            return o
        }
    },
    "Convolution3X3": { weighed($0, 3, 3) }, "Convolution5X5": { weighed($0, 5, 5) }, "Convolution7X7": { weighed($0, 7, 7) }, "Convolution9Horizontal": { weighed($0, 9, 1) }, "Convolution9Vertical": { weighed($0, 1, 9) },
    "ConvolutionRGB3X3": { weighed($0, 3, 3, opaque: true) }, "ConvolutionRGB5X5": { weighed($0, 5, 5, opaque: true) }, "ConvolutionRGB7X7": { weighed($0, 7, 7, opaque: true) }, "ConvolutionRGB9Horizontal": { weighed($0, 9, 1, opaque: true) }, "ConvolutionRGB9Vertical": { weighed($0, 1, 9, opaque: true) },
]

// MARK: Out of nothing

/// A colour for each place.
private func drawn(_ b: Box = .all, _ f: @escaping (Render) -> (Two) -> Four) -> CIImage {
    CIImage(b) { c, k in let p = Piece(c), f = f(k); for y in c.y0..<c.y1 { let t = p.row(y); for x in 0..<p.width { t[x] = f(Two(Float(c.x0 + x) + 0.5, Float(y) + 0.5)) } }; return p }
}
private func between(_ g: Given, _ at: @escaping (Two) -> Float) -> CIImage { let a = g.color("Color0"), b = g.color("Color1"); return drawn { k in let a = k.color(a), b = k.color(b); return { mix(a, b, at($0)) } } }
private func along(_ g: Given) -> (Two) -> Float { let p = g.point("Point0"), d = g.point("Point1") - p, l = d.x * d.x + d.y * d.y; return { q in let e = q - p; return l == 0 ? 0 : within((e.x * d.x + e.y * d.y) / l) } }
/// Of a part of a picture one number for each colour, or a few.
private func summed(_ g: Given, _ w: Int = 1, _ f: @escaping (Piece, Piece) -> Void) -> CIImage {
    let i = g.image, r = Box(g.vector("Extent").cgRectValue).cut(i.box)
    return CIImage(r.isEmpty ? .none : Box(0, 0, w, 1), [i], reach: Box.far) { b, k in let o = Piece(Box(0, 0, w, 1)); f(k.paint(i, r), o); return o.part(b) }
}
private func folded(_ f: @escaping (Four, Four) -> Four) -> Maker { { g in summed(g) { p, o in o.px[0] = (1..<p.count).reduce(p.px[0]) { f($0, p.px[$1]) } } } }

let made: [String: Maker] = [
    "ConstantColorGenerator": { g in CIImage(color: g.color("Color")) },
    "LinearGradient": { g in between(g, along(g)) },
    "SmoothLinearGradient": { g in let f = along(g); return between(g) { smooth(f($0)) } },
    "RadialGradient": { g in let c = g.point("Center"), a = g.number("Radius0"), b = g.number("Radius1"); return between(g) { let l = ($0 - c).length; return a == b ? (l < a ? 0 : 1) : within((l - a) / (b - a)) } },
    "GaussianGradient": { g in
        let c = g.point("Center"), r = g.number("Radius"), a = g.color("Color0"), b = g.color("Color1")
        return drawn(Box(CGRect(x: CGFloat(c.x - r), y: CGFloat(c.y - r), width: CGFloat(2 * r), height: CGFloat(2 * r)))) { k in let a = k.color(a), b = k.color(b); return { mix(a, b, smooth(($0 - c).length / r)) } }
    },
    "CheckerboardGenerator": { g in
        let c = g.point("Center"), w = max(0.001, g.number("Width")), s = g.number("Sharpness"), k = 1 / max(0.001, w * (1 - s))
        func on(_ v: Float) -> Float { let t = v / w, f = t - (t / 2).rounded(.down) * 2; return within((f < 1 ? min(f, 1 - f) : -min(f - 1, 2 - f)) * w * k + 0.5) }
        return between(g) { let d = $0 - c, x = on(d.x), y = on(d.y); return 1 - x * y - (1 - x) * (1 - y) }
    },
    "StripesGenerator": { g in
        let c = g.point("Center"), w = max(0.001, g.number("Width")), s = g.number("Sharpness"), k = 1 / max(0.001, w * (1 - s))
        return between(g) { let t = ($0.x - c.x) / w, f = t - (t / 2).rounded(.down) * 2; return within((f < 1 ? min(f, 1 - f) : -min(f - 1, 2 - f)) * w * k + 0.5) }
    },
    "RoundedRectangleGenerator": { g in
        let e = g.vector("Extent").cgRectValue, r = min(g.number("Radius"), Float(min(e.width, e.height)) / 2), c = Two(Float(e.midX), Float(e.midY)), h = Two(Float(e.width), Float(e.height)) / 2 - r, to = g.color("Color")
        return drawn(Box(e)) { k in let to = k.color(to); return { p in let d = p - c, q = Two(max(0, abs(d.x) - h.x), max(0, abs(d.y) - h.y)); return to * within(r + 0.5 - (r == 0 ? max(q.x, q.y) : q.length)) } }
    },
    "RandomGenerator": { _ in drawn { _ in { p in let a = stray(Int(p.x), Int(p.y)) + 0.5, b = stray(Int(p.y) &+ 7919, Int(p.x) &- 104_729) + 0.5; return Four(a.x * b.y, a.y * b.y, b.x * b.y, b.y) } } },

    "AreaAverage": { g in summed(g) { p, o in var s = SIMD4<Double>(); for i in 0..<p.count { s += SIMD4<Double>(p.px[i]) }; o.px[0] = Four(s / Double(max(1, p.count))) } },
    "AreaMaximum": folded { pointwiseMax($0, $1) },
    "AreaMinimum": folded { pointwiseMin($0, $1) },
    "AreaMaximumAlpha": folded { $0.w >= $1.w ? $0 : $1 },
    "AreaMinimumAlpha": folded { $0.w <= $1.w ? $0 : $1 },
    "AreaMinMax": { g in summed(g, 2) { p, o in (o.px[0], o.px[1]) = (1..<p.count).reduce((p.px[0], p.px[0])) { (pointwiseMin($0.0, p.px[$1]), pointwiseMax($0.1, p.px[$1])) } } },
    "ColumnAverage": { g in summed(g, Box(g.vector("Extent").cgRectValue).cut(g.image.box).width) { p, o in for x in 0..<p.width { var s = Four(); for y in 0..<p.box.height { s += p.px[y * p.width + x] }; o.px[x] = s / Float(p.box.height) } } },
    "RowAverage": { g in summed(g, Box(g.vector("Extent").cgRectValue).cut(g.image.box).height) { p, o in for y in 0..<p.box.height { var s = Four(); for x in 0..<p.width { s += p.px[y * p.width + x] }; o.px[y] = s / Float(p.width) } } },
    "AreaHistogram": { g in
        let n = max(1, min(2048, Int(g.number("Count")))), s = g.number("Scale")
        return summed(g, n) { p, o in
            let one = s / Float(p.count)
            func at(_ v: Float) -> Int { min(n - 1, max(0, Int(v * Float(n)))) }
            for i in 0..<p.count { let c = p.px[i]; o.px[at(c.x)].x += one; o.px[at(c.y)].y += one; o.px[at(c.z)].z += one; o.px[at(c.w)].w += one }
        }
    },
]
