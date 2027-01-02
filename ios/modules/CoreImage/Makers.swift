import CoreGraphics

// What each filter makes, by the name that it has without the `CI`. The sums are those that Apple's results come out of.

/// What a filter was told.
struct Given {
    let f: CIFilter
    var image: CIImage { f.picture("inputImage") }
    func other(_ k: String) -> CIImage { f.picture("input" + k) }
    func number(_ k: String) -> Float { Float(f.number("input" + k)) }
    func vector(_ k: String) -> CIVector { f.vector("input" + k) }
    func point(_ k: String) -> Two { let v = vector(k); return Two(Float(v.x), Float(v.y)) }
    func color(_ k: String) -> CIColor { f.color("input" + k) }
    func has(_ k: String) -> Bool { f["input" + k] != nil }
}
typealias Maker = (Given) -> CIImage?
let makes: [String: Maker] = colors.merging(blends) { $1 }.merging(shapes) { $1 }.merging(blurs) { $1 }.merging(made) { $1 }.merging(codes) { $1 }.merging(looks) { $1 }.merging(written) { $1 }

// MARK: Colours

private func table(_ s: Given, _ f: @escaping (Float) -> Four) -> CIImage { s.image.colored { _ in { f(within(lightness($0))) } } }
private func curve(_ c: [Float]) -> (Float) -> Float { { y in c.reversed().reduce(0) { $0 * y + $1 } } }

/// How light and how red or green, yellow or blue a colour is to the eye, in the white of paper.
private func lab(_ c: Four) -> Four {
    func f(_ t: Float) -> Float { t > 216 / 24_389 ? cbrt(t) : (24_389 / 27 * t + 16) / 116 }
    let x = f(0.45235 * c.x + 0.39953 * c.y + 0.148409 * c.z), y = f(0.222488 * c.x + 0.716873 * c.y + 0.060608 * c.z), z = f(0.016868 * c.x + 0.117668 * c.y + 0.865571 * c.z)
    return Four(116 * y - 16, 500 * (x - y), 200 * (y - z), 0)
}
private func unlab(_ c: Four) -> Four {
    func f(_ t: Float) -> Float { t > 6 / 29 ? t * t * t : (116 * t - 16) * 27 / 24_389 }
    let m = (c.x + 16) / 116, x = f(m + c.y / 500) * 0.9642, y = f(m), z = f(m - c.z / 200) * 0.8249
    return Four(3.1338561 * x - 1.6168667 * y - 0.4906146 * z, -0.9787684 * x + 1.9161415 * y + 0.0334540 * z, 0.0719453 * x - 0.2289914 * y + 1.4052427 * z, 0)
}

private let colors: [String: Maker] = [
    "ColorControls": { g in
        let s = g.number("Saturation"), b = g.number("Brightness"), c = g.number("Contrast")
        return g.image.colored { _ in { p in let l = lightness(p), q = Four(repeating: l) + (p - l) * s; return (q - 0.5) * c + 0.5 + b } }
    },
    "ColorMatrix": { g in
        let r = g.vector("RVector").four, gr = g.vector("GVector").four, b = g.vector("BVector").four, a = g.vector("AVector").four, more = g.vector("BiasVector").four
        func sum(_ x: Four) -> Float { x.x + x.y + x.z + x.w }
        return g.image.mapped { _ in { c in let c = straight(c); var o = Four(sum(c * r), sum(c * gr), sum(c * b), sum(c * a)) + more; o.w = within(o.w); return covering(o) } }
    },
    "ColorClamp": { g in let a = g.vector("MinComponents").four, b = g.vector("MaxComponents").four; return g.image.mapped { _ in { c in Four(min(b.x, max(a.x, c.x)), min(b.y, max(a.y, c.y)), min(b.z, max(a.z, c.z)), min(b.w, max(a.w, c.w))) } } },
    "ColorPolynomial": { g in
        let k = ["Red", "Green", "Blue", "Alpha"].map { g.vector($0 + "Coefficients").four }
        func f(_ k: Four, _ x: Float) -> Float { k.x + x * (k.y + x * (k.z + x * k.w)) }
        return g.image.mapped { _ in { c in let c = straight(c); return covering(Four(f(k[0], c.x), f(k[1], c.y), f(k[2], c.z), within(f(k[3], c.w)))) } }
    },
    "ColorCrossPolynomial": { g in
        let k = ["Red", "Green", "Blue"].map { n in let v = g.vector(n + "Coefficients"); return (0..<10).map { Float(v.value(at: $0)) } }
        return g.image.colored { _ in { c in let t = [c.x, c.y, c.z, c.x * c.x, c.y * c.y, c.z * c.z, c.x * c.y, c.y * c.z, c.z * c.x, 1]; func f(_ k: [Float]) -> Float { zip(k, t).reduce(0) { $0 + $1.0 * $1.1 } }; return Four(f(k[0]), f(k[1]), f(k[2]), 0) } }
    },
    "ExposureAdjust": { g in let k = pow(2, g.number("EV")); return g.image.mapped { _ in { c in var o = c * k; o.w = c.w; return o } } },
    "GammaAdjust": { g in let k = g.number("Power"); return g.image.colored { _ in { c in Four(pow(max(0, c.x), k), pow(max(0, c.y), k), pow(max(0, c.z), k), 0) } } },
    "HueAdjust": { g in
        // Around the line of greys, and as light as before.
        let a = g.number("Angle"), c = cos(a), s = sin(a), l = Four(0.2126, 0.7152, 0.0722, 0)
        let m = [Four(1, 0, 0, 0), Four(0, 1, 0, 0), Four(0, 0, 1, 0)], t = [Four(-0.2126, -0.7152, 0.9278, 0), Four(0.143, 0.14, -0.283, 0), Four(-0.7874, 0.7152, 0.0722, 0)]
        let r = (0..<3).map { l + (m[$0] - l) * c + t[$0] * s }
        func sum(_ x: Four) -> Float { x.x + x.y + x.z }
        return g.image.mapped { _ in { c in Four(sum(r[0] * c), sum(r[1] * c), sum(r[2] * c), c.w) } }
    },
    "WhitePointAdjust": { g in let w = g.color("Color"); return g.image.mapped { k in var w = k.color(w); w.w = 1; return { $0 * w } } },
    "TemperatureAndTint": { g in
        let m = whiter(from: g.vector("Neutral"), to: g.vector("TargetNeutral"))
        return g.image.mapped { _ in { c in var o = m[0] * c.x + m[1] * c.y + m[2] * c.z; o.w = c.w; return o } }
    },
    "ColorInvert": { g in g.image.colored { _ in { 1 - $0 } } },
    "ColorMonochrome": { g in
        let to = g.color("Color"), n = g.number("Intensity")
        return g.image.colored { k in let to = k.color(to); return { c in let l = lightness(c); return mix(c, l < 0.5 ? 2 * l * to : 1 - 2 * (1 - l) * (1 - to), n) } }
    },
    "SepiaTone": { g in
        let n = g.number("Intensity"), r = curve([0.0039, 0.126, 1.4898, -1.0056, 0.3859]), h = curve([0.0021, -0.0193, 0.7539, 0.3436, -0.0892]), b = curve([0, 0.0118, -0.0555, 0.2171, 0.7482])
        return g.image.colored { _ in { c in let y = within(lightness(c)).squareRoot(); return mix(c, Four(y == 0 ? 0 : r(y), y == 0 ? 0 : h(y), b(y), 0), n) } }
    },
    "FalseColor": { g in let a = g.color("Color0"), b = g.color("Color1"); return g.image.mapped { k in let a = k.color(a), b = k.color(b); return { c in mix(a, b, within(lightness(straight(c)))) * c.w } } },
    "ColorPosterize": { g in let n = max(2, g.number("Levels")) - 1; return g.image.colored { _ in { c in (c * n + 0.5).rounded(.down) / n } } },
    "ColorThreshold": { g in let t = g.number("Threshold"); return g.image.colored { _ in { c in Four(c.x > t ? 1 : 0, c.y > t ? 1 : 0, c.z > t ? 1 : 0, 0) } } },
    "ConvertRGBtoLab": { g in let n = g.number("Normalize") != 0; return g.image.colored { _ in { c in let l = lab(c); return n ? Four(l.x / 100, l.y / 128 + 0.5, l.z / 128 + 0.5, 0) : l } } },
    "ConvertLabToRGB": { g in let n = g.number("Normalize") != 0; return g.image.colored { _ in { c in unlab(n ? Four(c.x * 100, (c.y - 0.5) * 128, (c.z - 0.5) * 128, 0) : c) } } },
    "LabDeltaE": { g in
        // By the rule of 1994: in strong colours a difference is harder to see. How strong is the mean of the two, and nothing beside black.
        g.image.joined(g.other("Image2"), to: g.image.box.cut(g.other("Image2").box)) { a, b in
            let p = lab(straight(a)), q = lab(straight(b)), d = p - q, c = (p.y * p.y + p.z * p.z).squareRoot(), e = (q.y * q.y + q.z * q.z).squareRoot(), dc = c - e, dh = max(0, d.y * d.y + d.z * d.z - dc * dc)
            let m = (c * e).squareRoot(), sc = 1 + 0.045 * m, sh = 1 + 0.015 * m, v = (d.x * d.x + dc * dc / (sc * sc) + dh / (sh * sh)).squareRoot()
            return Four(v, v, v, 1)
        }
    },
    "MaximumComponent": { g in g.image.colored { _ in { Four(repeating: max($0.x, $0.y, $0.z)) } } },
    "MinimumComponent": { g in g.image.colored { _ in { Four(repeating: min($0.x, $0.y, $0.z)) } } },
    "SRGBToneCurveToLinear": { g in g.image.colored { _ in { Four(Light.exact($0.x), Light.exact($0.y), Light.exact($0.z), 0) } } },
    "LinearToSRGBToneCurve": { g in g.image.colored { _ in { Four(Light.curve($0.x), Light.curve($0.y), Light.curve($0.z), 0) } } },
    "ToneCurve": { g in
        // Through the five points without a bend, in the numbers that files have.
        let p = (0..<5).map { g.point("Point\($0)") }.sorted { $0.x < $1.x }, bends = bent(p)
        func f(_ v: Float) -> Float {
            let x = min(p[4].x, max(p[0].x, v)), i = p.indices.dropLast().first { x <= p[$0 + 1].x } ?? 3, h = max(1e-6, p[i + 1].x - p[i].x), a = (p[i + 1].x - x) / h, b = 1 - a
            return within(a * p[i].y + b * p[i + 1].y + ((a * a * a - a) * bends[i] + (b * b * b - b) * bends[i + 1]) * h * h / 6)
        }
        let t = (0...1024).map { Light.exact(f(Float($0) / 1024)) }
        func of(_ v: Float) -> Float { let x = within(Light.curve(v)) * 1024, i = min(1023, Int(x)); return t[i] + (t[i + 1] - t[i]) * (x - Float(i)) }
        return g.image.colored { k in k.inLight { Four(of($0.x), of($0.y), of($0.z), 0) } }
    },
    "ColorCube": { g in cubed(g, nil) },
    "ColorCubeWithColorSpace": { g in cubed(g, g.f.space("inputColorSpace")) },
    "Vignette": { g in
        // Dark where the corners are, by how far that is from the middle against half of the shorter side.
        let b = g.image.box, n = g.number("Intensity"), r = (4 - min(2, max(0, g.number("Radius")))) * Float(min(b.width, b.height)) / 2, c = Two(Float(b.x0 + b.x1), Float(b.y0 + b.y1)) / 2
        return b.isEndless ? g.image : g.image.placed { p, c0 in let d = p - c, v = pow(max(0, 1 - (d.x * d.x + d.y * d.y) / (r * r)), 2 * n); var o = c0 * v; o.w = c0.w; return o }
    },
    "VignetteEffect": { g in
        let c = g.point("Center"), r = max(1e-3, g.number("Radius")), n = g.number("Intensity"), k = 1 / (0.8 + 1.6 * g.number("Falloff"))
        return g.image.placed { p, c0 in
            let d = p - c, t = smooth(0.5 + ((d.x * d.x + d.y * d.y).squareRoot() / r - 1) * k)
            var o = c0 * (n < 0 ? 1 - 16 * n * t : Light.exact(max(0, 1 - n * t)))
            o.w = c0.w
            return o
        }
    },
    "Vibrance": { g in
        let n = min(1, max(-1, g.number("Amount")))
        return g.image.colored { _ in { c in
            let m = (c.x + c.y + c.z) / 3, lo = min(c.x, c.y, c.z), hi = max(c.x, c.y, c.z)
            guard m > 0, m < 1, hi > lo else { return c }
            // What is colourful already changes least, and so does skin.
            let s = within(max(1 - lo / m, (hi - m) / (1 - m))), skin = 1 - min(0.83, 1.72 * max(0, min(c.x - c.y, 2 * c.y - c.z)) / m)
            if n < 0 { return m + (c - m) * (1 + n * skin * (0.85 - 0.85 * s * (1 - s))) }
            let x = 2.63 * n, most = exp(1.02 - 1.2 * s), q = x / most
            return m + (c - m) * (1 + skin * (1 - s) * x / (1 + q * q * q * q).squareRoot().squareRoot())
        } }
    },
    "Thermal": ramped([(105, 0, 90), (105, 0, 91), (113, 0, 95), (144, 0, 116), (187, 0, 138), (226, 0, 146), (253, 59, 124), (254, 180, 129), (254, 230, 141), (239, 255, 148), (188, 255, 139), (92, 255, 137), (85, 255, 188), (103, 255, 251), (90, 177, 251), (88, 0, 251)]),
    "XRay": ramped([(249, 251, 232), (249, 250, 231), (248, 250, 231), (246, 247, 228), (242, 244, 224), (236, 238, 218), (230, 231, 210), (219, 221, 199), (207, 208, 183), (188, 190, 162), (165, 167, 133), (135, 137, 91), (87, 90, 22), (0, 0, 0), (0, 0, 0), (0, 0, 0)]),
    "MaskToAlpha": { g in g.image.mapped { _ in { Four(repeating: within($0.y)) } } },
    "PhotoEffectTonal": { g in
        // Light as numbers of a file have it, weighed as television did.
        let t: [Float] = ([24, 74, 129, 178, 214, 235] as [Float]).map { Light.exact($0 / 255) }
        return g.image.colored { k in k.inLight { c in let y = within(Light.curve(max(0, c.x)) * 0.299 + Light.curve(max(0, c.y)) * 0.587 + Light.curve(max(0, c.z)) * 0.114) * 5, i = min(4, Int(y)); return Four(repeating: t[i] + (t[i + 1] - t[i]) * (y - Float(i))) } }
    },
]
/// The second slopes of a curve through points that is straight at both ends.
private func bent(_ p: [Two]) -> [Float] {
    var c = [Float](repeating: 0, count: p.count), d = c
    for i in 1..<p.count - 1 {
        let h = max(1e-6, p[i].x - p[i - 1].x), k = max(1e-6, p[i + 1].x - p[i].x), m = 2 * (h + k) - h * c[i - 1]
        c[i] = k / m
        d[i] = (6 * ((p[i + 1].y - p[i].y) / k - (p[i].y - p[i - 1].y) / h) - h * d[i - 1]) / m
    }
    for i in stride(from: p.count - 2, to: 0, by: -1) { d[i] -= c[i] * d[i + 1] }
    return d
}
private func cubed(_ g: Given, _ space: CGColorSpace?) -> CIImage? {
    let n = Int(g.number("CubeDimension"))
    guard n > 1, let d = g.f["inputCubeData"] as? Data, d.count >= n * n * n * 16 else { return g.image }
    let t = d.withUnsafeBytes { b in (0..<n * n * n).map { Four(b.loadUnaligned(fromByteOffset: $0 * 16, as: Float.self), b.loadUnaligned(fromByteOffset: $0 * 16 + 4, as: Float.self), b.loadUnaligned(fromByteOffset: $0 * 16 + 8, as: Float.self), b.loadUnaligned(fromByteOffset: $0 * 16 + 12, as: Float.self)) } }
    let own = space.map { Numbers($0) }
    return g.image.mapped { k in let coded = own.map { n in k.toLight { n.from(light: $0) } }; return { c in
        guard c.w > 0 else { return c }
        let s = straight(c), p = (coded?(s) ?? s).clamped(lowerBound: Four(), upperBound: Four(repeating: 1)) * Float(n - 1)
        let x = min(n - 2, Int(p.x)), y = min(n - 2, Int(p.y)), z = min(n - 2, Int(p.z)), i = (z * n + y) * n + x
        func row(_ i: Int) -> Four { mix(t[i], t[i + 1], p.x - Float(x)) }
        func side(_ i: Int) -> Four { mix(row(i), row(i + n), p.y - Float(y)) }
        var o = mix(side(i), side(i + n * n), p.z - Float(z))
        if let own, o.w > 0 { o = k.taken(covering(own.light(of: straight(o)))) }
        return o * c.w
    } }
}
/// A colour for each of 16 steps of light.
private func ramped(_ all: [(Float, Float, Float)]) -> Maker { { g in
    let t = all.map { Four(Light.exact($0.0 / 255), Light.exact($0.1 / 255), Light.exact($0.2 / 255), 0) }
    return g.image.colored { k in k.inLight { c in let y = within(Light.curve(max(0, c.x * 0.299 + c.y * 0.587 + c.z * 0.114))) * 15, i = min(14, Int(y)); return mix(t[i], t[i + 1], y - Float(i)) } }
} }
/// What makes the white of one lamp that of another: the columns of a matrix.
private func whiter(from a: CIVector, to b: CIVector) -> [Four] {
    typealias D = SIMD3<Double>
    func white(_ v: CIVector) -> D {
        func at(_ t: Double) -> SIMD2<Double> { SIMD2((0.860117757 + 1.54118254e-4 * t + 1.28641212e-7 * t * t) / (1 + 8.42420235e-4 * t + 7.08145163e-7 * t * t), (0.317398726 + 4.22806245e-5 * t + 4.20481691e-8 * t * t) / (1 - 2.89741816e-5 * t + 1.61456053e-7 * t * t)) }
        let t = min(50_000, max(1000, Double(v.x))), d = at(t + 1) - at(t - 1), l = (d.x * d.x + d.y * d.y).squareRoot(), p = at(t) + SIMD2(-d.y, d.x) / l * Double(v.y) / -3000, n = 2 * p.x - 8 * p.y + 4, x = 3 * p.x / n, y = 2 * p.y / n
        return D(x / y, 1, (1 - x - y) / y)
    }
    func by(_ m: [D], _ v: D) -> D { m[0] * v.x + m[1] * v.y + m[2] * v.z }
    // The eye, as far as these sums go, sees a part of each of the three lights in every one of its own.
    let cone = [D(0.4704, 0.0730, 0.0201), D(0.4828, 0.8744, 0.0744), D(0.0468, 0.0526, 0.9055)], back = [D(2.3266, -0.1921, -0.0359), D(-1.2807, 1.2551, -0.0747), D(-0.0459, -0.0630, 1.1106)]
    let rgb = [D(3.2404542, -0.9692660, 0.0556434), D(-1.5371385, 1.8760108, -0.2040259), D(-0.4985314, 0.0415560, 1.0572252)]
    let k = by(cone, by(rgb, white(b))) / by(cone, by(rgb, white(a)))
    return [D(1, 0, 0), D(0, 1, 0), D(0, 0, 1)].map { let o = by(back, by(cone, $0) * k); return Four(Float(o.x), Float(o.y), Float(o.z), 0) }
}

// MARK: One over the other

private func light(_ c: Four) -> Float { c.x * 0.3 + c.y * 0.59 + c.z * 0.11 }
private func lit(_ c: Four, _ l: Float) -> Four {
    var o = c + (l - light(c))
    let n = min(o.x, o.y, o.z), x = max(o.x, o.y, o.z)
    if n < 0 { o = l + (o - l) * (l / (l - n)) }
    if x > 1 { o = l + (o - l) * ((1 - l) / (x - l)) }
    return o
}
private func range(_ c: Four) -> Float { max(c.x, c.y, c.z) - min(c.x, c.y, c.z) }
private func ranged(_ c: Four, _ s: Float) -> Four { let r = range(c); return r > 0 ? (c - min(c.x, c.y, c.z)) * (s / r) : Four() }
/// Where both are it is `f` of them, and else the one that is there.
private func blend(_ f: @escaping (Four, Four) -> Four) -> Maker { { g in g.image.joined(g.other("BackgroundImage")) { s, b in
    if s.w == 0 { return b }
    if b.w == 0 { return s }
    var o = f(straight(s), straight(b)) * (s.w * b.w) + s * (1 - b.w) + b * (1 - s.w)
    o.w = s.w + b.w - s.w * b.w
    return o
} } }
private func each(_ f: @escaping (Float, Float) -> Float) -> Maker { blend { Four(f($0.x, $1.x), f($0.y, $1.y), f($0.z, $1.z), 0) } }
private func compose(_ f: @escaping (Four, Four) -> Four) -> Maker { { g in g.image.joined(g.other("BackgroundImage"), f) } }
private func masked(_ f: @escaping (Four) -> Float) -> Maker { { g in
    let s = g.image, b = g.other("BackgroundImage"), m = g.other("MaskImage")
    return CIImage(s.box.with(b.box), [s, b, m]) { c, k in let p = k.paint(b, c).own, q = k.paint(s, c), w = k.paint(m, c); for i in 0..<p.count { p.px[i] = mix(p.px[i], q.px[i], within(f(w.px[i]))) }; return p }
} }
private let blends: [String: Maker] = [
    "SourceOverCompositing": { $0.image.composited(over: $0.other("BackgroundImage")) },
    "SourceInCompositing": compose { s, b in s * b.w },
    "SourceOutCompositing": compose { s, b in s * (1 - b.w) },
    "SourceAtopCompositing": compose { s, b in s * b.w + b * (1 - s.w) },
    "AdditionCompositing": compose { $0 + $1 },
    "MultiplyCompositing": compose { $0 * $1 },
    "MaximumCompositing": compose { pointwiseMax($0, $1) },
    "MinimumCompositing": compose { pointwiseMin($0, $1) },
    "MultiplyBlendMode": blend { $0 * $1 },
    "ScreenBlendMode": blend { $0 + $1 - $0 * $1 },
    "DarkenBlendMode": blend { pointwiseMin($0, $1) },
    "LightenBlendMode": blend { pointwiseMax($0, $1) },
    "DifferenceBlendMode": blend { pointwiseMax($0 - $1, $1 - $0) },
    "ExclusionBlendMode": blend { $0 + $1 - 2 * $0 * $1 },
    "OverlayBlendMode": each { s, b in b <= 0.5 ? 2 * s * b : 1 - 2 * (1 - s) * (1 - b) },
    "HardLightBlendMode": each { s, b in s <= 0.5 ? 2 * s * b : 1 - 2 * (1 - s) * (1 - b) },
    "SoftLightBlendMode": each { s, b in s <= 0.5 ? b - (1 - 2 * s) * b * (1 - b) : b + (2 * s - 1) * ((b <= 0.25 ? ((16 * b - 12) * b + 4) * b : b.squareRoot()) - b) },
    "ColorDodgeBlendMode": each { s, b in b <= 0 ? 0 : s >= 1 ? 1 : min(1, b / (1 - s)) },
    "ColorBurnBlendMode": each { s, b in b >= 1 ? 1 : s <= 0 ? 0 : 1 - min(1, (1 - b) / s) },
    "LinearDodgeBlendMode": each { min(1, $0 + $1) },
    "LinearBurnBlendMode": each { max(0, $0 + $1 - 1) },
    "LinearLightBlendMode": each { within($1 + 2 * $0 - 1) },
    "PinLightBlendMode": each { s, b in s <= 0.5 ? min(b, 2 * s) : max(b, 2 * s - 1) },
    "VividLightBlendMode": each { s, b in s <= 0.5 ? (s <= 0 ? (b >= 1 ? 1 : 0) : max(0, 1 - (1 - b) / (2 * s))) : b <= 0 ? 0 : s >= 1 ? 1 : min(1, b / (2 * (1 - s))) },
    "SubtractBlendMode": each { max(0, $1 - $0) },
    "DivideBlendMode": each { s, b in s <= 0 ? 1 : min(1, b / s) },
    "HueBlendMode": blend { s, b in lit(ranged(s, range(b)), light(b)) },
    "SaturationBlendMode": blend { s, b in lit(ranged(b, range(s)), light(b)) },
    "ColorBlendMode": blend { s, b in lit(s, light(b)) },
    "LuminosityBlendMode": blend { s, b in lit(b, light(s)) },
    "ColorAbsoluteDifference": { g in g.image.joined(g.other("Image2")) { a, b in let c = a * b.w - b * a.w; var o = pointwiseMax(c, -c) * a.w * b.w; o.w = a.w * b.w; return o } },
    "BlendWithMask": masked { $0.y },
    "BlendWithAlphaMask": masked { $0.w },
    "BlendWithRedMask": masked { $0.x },
    "BlendWithBlueMask": masked { $0.z },
    "Mix": { g in let n = g.number("Amount"); return g.image.joined(g.other("BackgroundImage")) { mix($1, $0, n) } },
    "DissolveTransition": { g in let t = within(g.number("Time")); return g.image.joined(g.other("TargetImage")) { mix($0, $1, t) } },
]
