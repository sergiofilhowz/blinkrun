@_spi(Modules) import CoreGraphics
import UIKit

// The px that lie on a surface, each half as large once more for what is far away. They stay as they are in the picture, and become light when
// they are read.

enum Tone {
    /// From a byte of sRGB to light, and from light in steps of 1/65535 to a byte.
    static let light: [Float] = (0..<256).map { linear(Float($0) / 255) }
    static let byte: [UInt8] = (0..<65_536).map { UInt8(curve(Float($0) / 65_535) * 255 + 0.5) }
    static func linear(_ v: Float) -> Float { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
    static func curve(_ v: Float) -> Float { v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055 }
    static func linear(_ c: V4) -> V4 { V4(linear(c.x), linear(c.y), linear(c.z), c.w) }
}

final class Texture {
    struct Level { let width: Int, height: Int, px: [UInt32] }
    private(set) var levels: [Level]
    let isClear: Bool
    init(_ i: CGImage, mips: Bool) {
        let w = i.width, h = i.height
        var px = [UInt32](repeating: 0, count: w * h)
        let c = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 4 * w, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h))
        c.flush()
        isClear = ![CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(i.alphaInfo) && px.contains { $0 >> 24 < 255 }
        if isClear {
            // Colours are kept whole: they are multiplied by how much of them there is as light, and not as bytes.
            for i in px.indices {
                let v = px[i], a = v >> 24
                if a == 255 || a == 0 { continue }
                func whole(_ c: UInt32) -> UInt32 { min(255, (c * 255 + a / 2) / a) }
                px[i] = whole(v & 255) | whole(v >> 8 & 255) << 8 | whole(v >> 16 & 255) << 16 | a << 24
            }
        }
        levels = [Level(width: w, height: h, px: px)]
        if mips { while let l = levels.last, l.width > 1 || l.height > 1 { levels.append(Self.half(l)) } }
    }
    /// One that is worked out: `f` says the light of each px.
    init(_ w: Int, _ h: Int, _ f: (Int, Int) -> V4) {
        var px = [UInt32](); px.reserveCapacity(w * h)
        for y in 0..<h { for x in 0..<w { px.append(Self.packed(f(x, y))) } }
        (levels, isClear) = ([Level(width: w, height: h, px: px)], false)
    }
    init(_ w: Int, _ h: Int, _ px: [UInt32]) { (levels, isClear) = ([Level(width: w, height: h, px: px)], false) }
    @inline(__always) func px(_ x: Int, _ y: Int) -> V4 { let l = levels[0]; return Self.light(l.px.withUnsafeBufferPointer { $0[y * l.width + x] }) }
    private static func half(_ l: Level) -> Level {
        let w = max(1, l.width / 2), h = max(1, l.height / 2)
        var out = [UInt32](repeating: 0, count: w * h)
        l.px.withUnsafeBufferPointer { p in
            for y in 0..<h { for x in 0..<w {
                let x0 = min(2 * x, l.width - 1), x1 = min(2 * x + 1, l.width - 1), y0 = min(2 * y, l.height - 1) * l.width, y1 = min(2 * y + 1, l.height - 1) * l.width
                let c = (Self.light(p[y0 + x0]) + Self.light(p[y0 + x1]) + Self.light(p[y1 + x0]) + Self.light(p[y1 + x1])) / 4
                out[y * w + x] = Self.packed(c)
            } }
        }
        return Level(width: w, height: h, px: out)
    }
    @inline(__always) static func light(_ v: UInt32) -> V4 {
        Tone.light.withUnsafeBufferPointer { t in
            let c = V4(t[Int(v & 255)], t[Int(v >> 8 & 255)], t[Int(v >> 16 & 255)], 1)
            return v >> 24 == 255 ? c : c * (Float(v >> 24) / 255)
        }
    }
    static func packed(_ c: V4) -> UInt32 {
        func b(_ v: Float) -> UInt32 { UInt32(Tone.byte[Int(max(0, min(1, v)) * 65_535 + 0.5)]) }
        let k = c.w, c = k > 0 && k < 1 ? V4(c.xyz / k, k) : c
        return b(c.x) | b(c.y) << 8 | b(c.z) << 16 | UInt32(max(0, min(1, c.w)) * 255 + 0.5) << 24
    }

    /// What lies at a place, 0 to 1 across and down. `across` and `down` are where the next px on the screen are from there. Where a surface is seen from
    /// the side they differ in length, and the shorter one says how fine a picture is taken, so that it stays sharp along that.
    func at(_ p: SIMD2<Float>, _ across: SIMD2<Float>, _ down: SIMD2<Float>, _ how: How) -> V4 {
        let size = SIMD2(Float(levels[0].width), Float(levels[0].height)), a = simd_length(across * size), b = simd_length(down * size)
        return at(p.x, p.y, max(min(a, b), max(a, b) / 16) / max(size.x, size.y), how)
    }
    /// `step` is how far the next px is, in parts of the whole.
    func at(_ s: Float, _ t: Float, _ step: Float, _ how: How) -> V4 {
        guard s.isFinite, t.isFinite else { return V4() }
        guard levels.count > 1, how.mip != .none else { return one(levels[0], s, t, how.near(step * Float(max(levels[0].width, levels[0].height)) <= 1), how) }
        let far = max(0, log2(max(1e-9, step * Float(max(levels[0].width, levels[0].height))))), nearest = how.near(far <= 0)
        if how.mip == .nearest { return one(levels[min(levels.count - 1, Int(far + 0.5))], s, t, nearest, how) }
        let i = min(levels.count - 1, Int(far)), k = far - Float(i), a = one(levels[i], s, t, nearest, how)
        return k <= 0 || i + 1 >= levels.count ? a : a + (one(levels[i + 1], s, t, nearest, how) - a) * k
    }
    struct How {
        var s = SCNWrapMode.clamp, t = SCNWrapMode.clamp, small = SCNFilterMode.linear, large = SCNFilterMode.linear, mip = SCNFilterMode.none, plain = false
        func near(_ isLarge: Bool) -> Bool { (isLarge ? large : small) == .nearest }
    }
    @inline(__always) private func wrapped(_ i: Int, _ n: Int, _ w: SCNWrapMode) -> Int {
        switch w {
        case .clamp: return max(0, min(n - 1, i))
        case .repeat: let k = i % n; return k < 0 ? k + n : k
        case .mirror: var k = i % (2 * n); if k < 0 { k += 2 * n }; return k < n ? k : 2 * n - 1 - k
        case .clampToBorder: return i < 0 || i >= n ? -1 : i
        }
    }
    private func one(_ l: Level, _ s: Float, _ t: Float, _ near: Bool, _ how: How) -> V4 {
        l.px.withUnsafeBufferPointer { px in
            @inline(__always) func texel(_ x: Int, _ y: Int) -> V4 {
                let i = wrapped(x, l.width, how.s), j = wrapped(y, l.height, how.t)
                guard i >= 0, j >= 0 else { return V4() }
                let v = px[j * l.width + i]
                // Numbers that aren't colours, as those of a map of normals, are read as they stand.
                return how.plain ? V4(Float(v & 255), Float(v >> 8 & 255), Float(v >> 16 & 255), Float(v >> 24)) / 255 : Self.light(v)
            }
            // Far out of the picture there is nothing more to find by going further.
            let x = max(-1e6, min(1e6, s * Float(l.width))), y = max(-1e6, min(1e6, t * Float(l.height)))
            if near { return texel(Int(x.rounded(.down)), Int(y.rounded(.down))) }
            let u = x - 0.5, v = y - 0.5, i = Int(u.rounded(.down)), j = Int(v.rounded(.down)), a = u - Float(i), b = v - Float(j)
            let p = texel(i, j), q = texel(i + 1, j), r = texel(i, j + 1), w = texel(i + 1, j + 1), up = p + (q - p) * a, low = r + (w - r) * a
            return up + (low - up) * b
        }
    }
}

/// What a property of a material says for each px: one colour, or a picture.
struct Source {
    var color = V4(1, 1, 1, 1), texture: Texture?, how = Texture.How(), matrix: (SIMD2<Float>, SIMD2<Float>, SIMD2<Float>)?, channel = 0, strength: Float = 1, only: Int?
    /// Nil where the property says nothing at all.
    /// `plain`: it is numbers and not colours; `raw`: as they are, how much light goes through, and one number is all of it.
    init?(_ p: SCNMaterialProperty, plain: Bool = false, raw: Bool = false) {
        strength = Float(p.intensity)
        channel = p.mappingChannel
        if let c = tint(p.contents, raw: plain) { let l = plain ? c : Tone.linear(c); color = raw ? c : V4(l.xyz * l.w, l.w); return }
        switch p.contents {
        case nil: return nil
        case let n as NSNumber: color = V4(repeating: n.floatValue); if !raw { color.w = 1 }; return
        case let n? where number(n) != nil: color = V4(repeating: Float(number(n)!)); if !raw { color.w = 1 }; return
        default: break
        }
        if p.picture == nil { guard let i = Source.image(p.contents!) else { return nil }; p.picture = Texture(i, mips: p.mipFilter != .none) }
        texture = p.picture
        how = Texture.How(s: p.wrapS, t: p.wrapT, small: p.minificationFilter, large: p.magnificationFilter, mip: p.mipFilter, plain: plain || raw)
        only = [SCNColorMask.red, .green, .blue, .alpha].firstIndex(of: p.textureComponents)
        let m = M4(p.contentsTransform)
        if m != matrix_identity_float4x4 { let c = m.columns; matrix = (SIMD2(c.0.x, c.0.y), SIMD2(c.1.x, c.1.y), SIMD2(c.3.x, c.3.y)) }
    }
    static func image(_ c: Any) -> CGImage? {
        switch c {
        case let i as UIImage: return i.seenImage ?? UIGraphicsImageRenderer(size: i.size).image { _ in i.draw(at: .zero) }.cgImage
        case let i as CGImage: return i
        case let n as String:
            if n.hasPrefix("/") { return UIImage(contentsOfFile: n)?.cgImage }
            return UIImage(named: n)?.seenImage ?? Bundle.main.url(forResource: n, withExtension: nil).flatMap { UIImage(contentsOfFile: $0.path)?.cgImage }
        case let u as URL: return (try? Data(contentsOf: u)).flatMap { UIImage(data: $0)?.cgImage }
        case let l as CALayer: return UIGraphicsImageRenderer(size: l.bounds.size).image { l.render(in: $0.cgContext) }.cgImage
        case let v as UIView: return UIGraphicsImageRenderer(size: v.bounds.size).image { v.layer.render(in: $0.cgContext) }.cgImage
        default: unready("a surface of SceneKit with \(type(of: c)) on it")
        }
    }
    @inline(__always) func at(_ uv: SIMD2<Float>, _ across: SIMD2<Float>, _ down: SIMD2<Float>) -> V4 {
        guard let texture else { return color }
        var p = uv, x = across, y = down
        if let m = matrix { p = m.0 * uv.x + m.1 * uv.y + m.2; x = m.0 * across.x + m.1 * across.y; y = m.0 * down.x + m.1 * down.y }
        let c = texture.at(p, x, y, how)
        // One part of a picture is how much there is of white.
        return only.map { V4(repeating: c[$0]) } ?? c
    }
    var isPicture: Bool { texture != nil }
    var isClear: Bool { texture?.isClear ?? (color.w < 1) }
}

/// What lies all around: the six sides of a cube. A picture of the whole round is made into one, as an iPhone does, which is why it's a little less sharp.
final class Around {
    private let sides: [Texture], size: Int
    init?(_ contents: Any?) {
        func cut(_ i: CGImage, _ n: Int, _ at: (Int) -> CGPoint) -> [CGImage] { (0..<6).compactMap { i.cropping(to: CGRect(origin: at($0), size: CGSize(width: n, height: n))) } }
        var all: [CGImage] = [], round: Texture?
        if let six = contents as? [Any], six.count == 6 { all = six.compactMap { Source.image($0) } }
        else {
            guard let contents, tint(contents) == nil, number(contents) == nil, let i = Source.image(contents) else { return nil }
            // Six squares one under the other, or beside each other.
            if i.height == 6 * i.width { all = cut(i, i.width) { CGPoint(x: 0, y: $0 * i.width) } }
            else if i.width == 6 * i.height { all = cut(i, i.height) { CGPoint(x: $0 * i.height, y: 0) } }
            else if i.width == 2 * i.height { round = Texture(i, mips: false) }
            else { return nil }
        }
        if let round {
            let n = max(1, round.levels[0].height), how = Texture.How(s: .repeat, t: .clamp)
            size = n
            sides = (0..<6).map { i in
                Texture(n, n) { x, y in
                    let d = simd_normalize(Self.way(i, (Float(x) + 0.5) / Float(n) * 2 - 1, (Float(y) + 0.5) / Float(n) * 2 - 1))
                    return round.at(0.75 + atan2(d.x, -d.z) / (2 * .pi), acos(max(-1, min(1, d.y))) / .pi, 0, how)
                }
            }
            return
        }
        guard all.count == 6, all.allSatisfy({ $0.width == all[0].width && $0.height == all[0].width }) else { return nil }
        sides = all.map { Texture($0, mips: false) }
        size = all[0].width
    }
    /// All of one colour.
    init(_ c: V4) { size = 1; sides = (0..<6).map { _ in Texture(1, 1) { _, _ in c } } }

    // Right, left, top, bottom, front and back, seen from within; the front lies before who looks along -z.
    @inline(__always) private static func way(_ i: Int, _ s: Float, _ t: Float) -> V3 {
        switch i { case 0: V3(1, -t, s); case 1: V3(-1, -t, -s); case 2: V3(s, 1, -t); case 3: V3(s, -1, t); case 4: V3(s, -t, -1); default: V3(-s, -t, 1) }
    }
    @inline(__always) private static func side(_ d: V3) -> (Int, Float, Float) {
        let a = simd_abs(d)
        if a.x >= a.y, a.x >= a.z { return d.x > 0 ? (0, d.z / a.x, -d.y / a.x) : (1, -d.z / a.x, -d.y / a.x) }
        if a.y >= a.z { return d.y > 0 ? (2, d.x / a.y, -d.z / a.y) : (3, d.x / a.y, d.z / a.y) }
        return d.z < 0 ? (4, d.x / a.z, -d.y / a.z) : (5, -d.x / a.z, -d.y / a.z)
    }
    func at(_ d: V3) -> V4 {
        let (i, s, t) = Self.side(d), n = Float(size), u = (s + 1) / 2 * n - 0.5, v = (t + 1) / 2 * n - 0.5
        guard u.isFinite, v.isFinite else { return V4() }
        let x = Int(u.rounded(.down)), y = Int(v.rounded(.down)), a = u - Float(x), b = v - Float(y)
        func px(_ x: Int, _ y: Int) -> V4 {
            if x >= 0, y >= 0, x < size, y < size { return sides[i].px(x, y) }
            // Over the edge the next side goes on.
            let (j, s, t) = Self.side(Self.way(i, (Float(x) + 0.5) / n * 2 - 1, (Float(y) + 0.5) / n * 2 - 1))
            return sides[j].px(max(0, min(size - 1, Int((s + 1) / 2 * n))), max(0, min(size - 1, Int((t + 1) / 2 * n))))
        }
        let up = px(x, y) * (1 - a) + px(x + 1, y) * a, low = px(x, y + 1) * (1 - a) + px(x + 1, y + 1) * a
        return up * (1 - b) + low * b
    }
}
