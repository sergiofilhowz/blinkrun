import UIKit

// The px of a scene, made on the processor. A frame is made in bands of rows, so that what each px needs besides its colour, a depth and the samples of
// its edges, is only there for a few rows at a time. Colours are light (linear) until a band is done.

/// A light of the scene, as a surface needs it.
struct Lamp {
    enum Kind { case around, far, point, cone }
    /// What 1000 of the light of a lamp is at a distance of 1, where a surface is as it is in the world: an iPhone counts it in candelas there.
    static let candelas: Float = 1000 / .pi
    var kind: Kind, color: V3, at: V3, way: V3, start: Float, end: Float, falloff: Float, inner: Float, outer: Float, mask: Int, shadow: Shadow?

    init?(_ l: SCNLight, _ n: SCNNode) {
        switch l.type {
        case .ambient: kind = .around
        case .directional: kind = .far
        case .omni: kind = .point
        case .spot: kind = .cone
        case .probe: return nil
        default: unready("a light of SceneKit of the kind \(l.type.rawValue)")
        }
        let m = n.shownWorld, c = Tone.linear(tint(l.color) ?? V4(1, 1, 1, 1)).xyz * Float(l.intensity / 1000)
        color = l.temperature == 6500 ? c : c * Lamp.warmth(Float(l.temperature))
        (at, way) = (Mat.point(m, V3()), simd_normalize(Mat.way(m, V3(0, 0, -1))))
        (start, end, falloff) = (Float(l.attenuationStartDistance), Float(l.attenuationEndDistance), Float(l.attenuationFalloffExponent))
        (inner, outer) = (cos(Float(l.spotInnerAngle) * .pi / 360), cos(Float(l.spotOuterAngle) * .pi / 360))
        mask = l.categoryBitMask
    }
    /// The light that is there when a scene has none: it comes from who looks.
    init(from eye: M4) {
        (kind, color, at, way) = (.far, V3(1, 1, 1), Mat.point(eye, V3()), simd_normalize(Mat.way(eye, V3(0, 0, -1))))
        (start, end, falloff, inner, outer, mask) = (0, 0, 2, 1, 1, -1)
    }
    /// The colour of something that hot, against that of 6500 K.
    static func warmth(_ k: Float) -> V3 {
        // Krystek's line through the chart of colours, and from there to red, green and blue.
        func black(_ t: Float) -> V3 {
            let u = (0.860117757 + t * (1.54118254e-4 + t * 1.28641212e-7)) / (1 + t * (8.42420235e-4 + t * 7.08145163e-7)), v = (0.317398726 + t * (4.22806245e-5 + t * 4.20481691e-8)) / (1 + t * (1.61456053e-7 * t - 2.89741816e-5))
            let x = 1.5 * u / v, z = (4 - u - 10 * v) / (2 * v)
            return V3(3.2404542 * x - 1.5371385 - 0.4985314 * z, 1.8760108 - 0.9692660 * x + 0.0415560 * z, 0.0556434 * x - 0.2040259 + 1.0572252 * z)
        }
        let c = pointwiseMax(black(k) / black(6500), V3())
        return c / max(c.x, c.y, c.z)
    }
    /// From where its light comes to a place, and how much of it gets there. As in the world only its end counts, and it fades towards that by itself.
    @inline(__always) func reach(_ p: V3, asInWorld: Bool = false) -> (V3, Float) {
        if kind == .far { return (-way, 1) }
        let d = at - p, far = simd_length(d), l = far > 0 ? d / far : V3(0, 1, 0)
        var k: Float = 1
        if end > 0, asInWorld { let t = far / end, q = max(0, 1 - t * t * t * t); k = q * q }
        else if end > 0 { let t = end > start ? max(0, min(1, (end - far) / (end - start))) : far < end ? 1 : 0; k = falloff == 1 ? t : falloff == 2 ? t * t : t > 0 ? pow(t, falloff) : 0 }
        if kind == .cone { let c = -simd_dot(l, way); k *= inner > outer ? max(0, min(1, (c - outer) / (inner - outer))) : c >= outer ? 1 : 0 }
        return (l, k)
    }
}

/// How far a light gets before something is in its way. One that shines to all sides has six of them (`sides`), around the place where it is.
final class Shadow {
    /// How much further from its light something stands for that, as much as ever and for how much it leans: fitted to an iPhone's pictures.
    static func back(_ l: SCNLight) -> Float { l.type == .directional ? 0.0055 : 0.0008 }
    static let leans: Float = 2
    let m: M4, size: Int, color: V4, radius: Float, count: Int, isLast: Bool
    var depth: [Float], sides: [Shadow] = [], middle = V3()
    init(_ m: M4, _ size: Int, _ l: SCNLight) {
        (self.m, self.size) = (m, size)
        color = Tone.linear(tint(l.shadowColor) ?? V4(0, 0, 0, 0.5))
        (radius, count) = (l.type == .omni ? 0 : Float(l.shadowRadius), l.shadowSampleCount > 2 ? l.shadowSampleCount : 1)
        // Laid over what is there once all is lit, in its own colour; else it only keeps the light away.
        isLast = l.shadowMode == .deferred
        depth = [Float](repeating: 0, count: size * size)
    }
    /// How much of the light is kept from a place: 0 to 1.
    func at(_ p: V3) -> Float {
        if !sides.isEmpty {
            let d = p - middle, a = simd_abs(d)
            return sides[a.x >= a.y && a.x >= a.z ? (d.x > 0 ? 0 : 1) : a.y >= a.z ? (d.y > 0 ? 2 : 3) : d.z > 0 ? 4 : 5].at(p)
        }
        let c = Mat.of(m, V4(p, 1))
        guard c.w > 0 else { return 0 }
        let v = c.xyz / c.w, x = (v.x + 1) / 2 * Float(size), y = (1 - v.y) / 2 * Float(size), z = v.z
        guard v.z >= 0, x >= 0, y >= 0, x < Float(size), y < Float(size) else { return 0 }
        return depth.withUnsafeBufferPointer { d in
            @inline(__always) func one(_ x: Float, _ y: Float) -> Float {
                let u = x - 0.5, w = y - 0.5, i = Int(u.rounded(.down)), j = Int(w.rounded(.down)), a = u - Float(i), b = w - Float(j)
                @inline(__always) func t(_ i: Int, _ j: Int) -> Float { i < 0 || j < 0 || i >= size || j >= size ? 0 : d[j * size + i] > z ? 1 : 0 }
                let up = t(i, j) * (1 - a) + t(i + 1, j) * a, low = t(i, j + 1) * (1 - a) + t(i + 1, j + 1) * a
                return up * (1 - b) + low * b
            }
            if count <= 1 || radius <= 0 { return one(x, y) }
            var sum: Float = 0
            for i in 0..<count {
                // Places spread evenly over a disc.
                let r = radius * (Float(i) + 0.5).squareRoot() / Float(count).squareRoot(), a = Float(i) * 2.3999632
                sum += one(x + r * cos(a), y + r * sin(a))
            }
            return sum / Float(count)
        }
    }
}

/// What a material says, ready to be asked for each px.
struct Coat {
    enum Model { case constant, lambert, phong, blinn, physical, shadow }
    let model: Model; private(set) var diffuse: Source?; let specular: Source?, emission: Source?, transparent: Source?, reflective: Source?, multiply: Source?, normal: Source?, occlusion: Source?, shines: Source?, metalness: Source?, roughness: Source?, ambient: Source?, coat: Source?, coatRoughness: Source?, coatNormal: Source?
    let shininess: Float, opacity: Float, fresnel: Float, layers: Layers, mode: SCNTransparencyMode, blend: SCNBlendMode, culls: SCNCullMode?, reads: Bool, writes: Bool, mask: SCNColorMask, fill: SCNFillMode, around: Around?, normalStrength: Float
    /// Whether what lies below it is seen through it, and how much there is of a colour that is clear by itself: it is multiplied by that once more.
    let isClear: Bool, thin: Float, byCorners: Bool
    /// What is there twice, as a ball that lets light through: all as it comes, only what is nearest, or the far side and then the near one.
    enum Layers { case all, one, two }
    /// `repeats`: on a floor a picture comes again and again, if nobody said how else.
    init(_ m: SCNMaterial, _ opacity: Float, repeats: Bool = false) {
        switch m.lightingModel {
        case .constant: model = .constant
        case .lambert: model = .lambert
        case .phong: model = .phong
        case .physicallyBased: model = .physical
        case .shadowOnly: model = .shadow
        default: model = .blinn
        }
        if m.program != nil || m.shaderModifiers?.isEmpty == false { unready("shaders of a surface of SceneKit") }
        if m.displacement.contents != nil, tint(m.displacement.contents) == nil { unready("a surface of SceneKit that is moved by a picture (displacement)") }
        func black(_ p: SCNMaterialProperty, plain: Bool = false) -> Source? { let s = Source(p, plain: plain); return s.map { !$0.isPicture && $0.color.xyz == V3() } == true ? nil : s }
        func white(_ p: SCNMaterialProperty, raw: Bool = false) -> Source? { let s = Source(p, raw: raw); return s.map { !$0.isPicture && $0.strength == 1 && $0.color == V4(1, 1, 1, 1) } == true ? nil : s }
        diffuse = Source(m.diffuse); specular = black(m.specular); emission = black(m.emission); transparent = white(m.transparent, raw: true); multiply = white(m.multiply)
        ambient = m.locksAmbientWithDiffuse ? nil : Source(m.ambient)
        occlusion = white(m.ambientOcclusion); shines = black(m.selfIllumination)
        metalness = black(m.metalness, plain: true); roughness = Source(m.roughness, plain: true)
        coat = black(m.clearCoat, plain: true); coatRoughness = Source(m.clearCoatRoughness, plain: true)
        let n = Source(m.normal, plain: true), o = Source(m.clearCoatNormal, plain: true)
        coatNormal = o?.isPicture == true ? o : nil
        normal = n?.isPicture == true ? n : nil
        normalStrength = Float(m.normal.intensity)
        around = tint(m.reflective.contents) == nil ? Around(m.reflective.contents) : nil
        reflective = around == nil ? black(m.reflective) : Source(SCNMaterialProperty(contents: UIColor.white)).map { var s = $0; s.strength = Float(m.reflective.intensity); return s }
        (shininess, self.opacity, fresnel, mode, blend) = (Float(m.shininess) * 128, model == .physical || m.blendMode != .alpha ? opacity : opacity * Float(m.transparency), Float(m.fresnelExponent), m.transparencyMode, m.blendMode)
        culls = m.isDoubleSided ? nil : m.cullMode
        (reads, writes, mask, fill) = (m.readsFromDepthBuffer, m.writesToDepthBuffer, m.colorBufferWriteMask, m.fillMode)
        byCorners = !m.isLitPerPixel
        // What is as rough or smooth as in the world, or adds itself to what is there, has no transparency of its own, only that of its colour, its picture and its node.
        thin = model != .physical && diffuse?.isPicture == false ? diffuse!.color.w : 1
        isClear = self.opacity < 1 || m.blendMode != .alpha && m.blendMode != .replace || diffuse?.isClear == true || transparent != nil || model == .shadow
        if repeats { if m.diffuse.wrapS == .clamp { diffuse?.how.s = .repeat }; if m.diffuse.wrapT == .clamp { diffuse?.how.t = .repeat } }
        layers = !isClear ? .all : m.transparencyMode == .singleLayer ? .one : m.transparencyMode == .dualLayer ? .two : .all
    }
}

/// Corners and triangles of something, where they are on the screen.
struct Spots {
    /// Across and down in px, how near it is (more is nearer), and one by the distance.
    var at: [V4] = [], world: [V3] = [], normals: [V3] = [], maps: [[SIMD2<Float>]] = [], colors: [V4] = [], tangents: [V4] = []
    var corners: [SIMD3<Int32>] = [], low = 0, high = 0, isThin = false

    /// `m` goes from the mesh to the world, `sight` from there to a square from -1 to 1, where 0 is the farthest and 1 the nearest.
    init?(_ mesh: Mesh, _ part: Mesh.Part, _ m: M4, _ sight: M4, _ wide: Int, _ tall: Int, all: Bool, lines: Bool, pixel: Float = 1) {
        let n = mesh.points.count, both = Mat.then(m, sight), (w, h) = (Float(wide), Float(tall))
        var clip = [V4](repeating: V4(), count: n)
        mesh.points.withUnsafeBufferPointer { p in clip.withUnsafeMutableBufferPointer { c in for i in 0..<n { c[i] = Mat.of(both, V4(p[i], 1)) } } }
        if all {
            world = mesh.points.map { Mat.point(m, $0) }
            let turn = Mat.normals(m)
            normals = mesh.normals.map { turn * $0 }
            maps = mesh.maps
            colors = mesh.colors
        }
        // What lies on the far side of who looks can't be put on the screen, so it's cut away.
        func sides(_ c: V4) -> Int { (c.z > c.w ? 1 : 0) | (c.z < 0 ? 2 : 0) | (c.x > 40 * c.w ? 4 : 0) | (c.x < -40 * c.w ? 8 : 0) | (c.y > 40 * c.w ? 16 : 0) | (c.y < -40 * c.w ? 32 : 0) }
        func over(_ c: V4, _ k: Int) -> Float { switch k { case 0: c.w - c.z; case 1: c.z; case 2: 40 * c.w - c.x; case 3: 40 * c.w + c.x; case 4: 40 * c.w - c.y; default: 40 * c.w + c.y } }
        func between(_ a: Int32, _ b: Int32, _ k: Int) -> Int32 {
            let (i, j) = (Int(a), Int(b)), p = over(clip[i], k), q = over(clip[j], k), t = p / (p - q)
            clip.append(clip[i] + (clip[j] - clip[i]) * t)
            if all {
                world.append(world[i] + (world[j] - world[i]) * t)
                if !normals.isEmpty { normals.append(normals[i] + (normals[j] - normals[i]) * t) }
                if !colors.isEmpty { colors.append(colors[i] + (colors[j] - colors[i]) * t) }
                for s in maps.indices where !maps[s].isEmpty { maps[s].append(maps[s][i] + (maps[s][j] - maps[s][i]) * t) }
            }
            return Int32(clip.count - 1)
        }
        func cut(_ shape: [Int32], open: Bool) -> [Int32] {
            var shape = shape
            for k in 0..<6 where shape.contains(where: { sides(clip[Int($0)]) & (1 << k) != 0 }) {
                var out: [Int32] = []
                for i in shape.indices {
                    if open && i == shape.count - 1 { if over(clip[Int(shape[i])], k) >= 0 { out.append(shape[i]) }; break }
                    let a = shape[i], b = shape[(i + 1) % shape.count], p = over(clip[Int(a)], k) >= 0, q = over(clip[Int(b)], k) >= 0
                    if p { out.append(a) }
                    if p != q { out.append(between(a, b, k)) }
                }
                shape = out
                if shape.isEmpty { break }
            }
            return shape
        }
        func onScreen(_ c: V4) -> V4 { let i = 1 / c.w; return V4((c.x * i + 1) / 2 * w, (1 - c.y * i) / 2 * h, c.z * i, i) }
        var strokes: [(Int32, Int32)] = []
        let list = part.corners
        switch part.type {
        case .line: for i in stride(from: 0, to: list.count - 1, by: 2) { strokes.append((list[i], list[i + 1])) }
        case .point: break
        default:
            if lines { for i in stride(from: 0, to: list.count - 2, by: 3) { strokes += [(list[i], list[i + 1]), (list[i + 1], list[i + 2]), (list[i + 2], list[i])] }; break }
            corners.reserveCapacity(list.count / 3)
            for i in stride(from: 0, to: list.count - 2, by: 3) {
                let t = SIMD3(list[i], list[i + 1], list[i + 2]), a = sides(clip[Int(t.x)]), b = sides(clip[Int(t.y)]), c = sides(clip[Int(t.z)])
                if a & b & c != 0 { continue }
                if a | b | c == 0 { corners.append(t); continue }
                let s = cut([t.x, t.y, t.z], open: false)
                if s.count > 2 { for k in 1..<s.count - 1 { corners.append(SIMD3(s[0], s[k], s[k + 1])) } }
            }
        }
        if part.type == .point || !strokes.isEmpty {
            // Lines and points are as thick as they are on the screen: each is two triangles there.
            var to = Spots()
            to.isThin = true
            func put(_ i: Int32, _ p: V4) -> Int32 {
                let i = Int(i)
                to.at.append(p)
                if all {
                    to.world.append(world[i])
                    if !normals.isEmpty { to.normals.append(normals[i]) }
                    if !colors.isEmpty { to.colors.append(colors[i]) }
                    if to.maps.isEmpty { to.maps = maps.map { _ in [] } }
                    for s in maps.indices where !maps[s].isEmpty { to.maps[s].append(maps[s][i]) }
                }
                return Int32(to.at.count - 1)
            }
            func o(_ p: V4, _ r: SIMD2<Float>) -> V4 { V4(p.x + r.x, p.y + r.y, p.z, p.w) }
            for (a, b) in strokes {
                let s = cut([a, b], open: true)
                guard s.count == 2 else { continue }
                let p = onScreen(clip[Int(s[0])]), q = onScreen(clip[Int(s[1])]), half = 0.5 * pixel
                // One px across in each row, or one down in each column of a line that lies flat; what is exactly between two goes to the first.
                let r = abs(q.y - p.y) > abs(q.x - p.x) ? SIMD2(half, 0) : SIMD2(0, half), least = SIMD2<Float>(-1, -1) / 128
                let i = put(s[0], o(p, r + least)), j = put(s[0], o(p, least - r)), k = put(s[1], o(q, least - r)), l = put(s[1], o(q, r + least))
                to.corners += [SIMD3(i, j, k), SIMD3(i, k, l)]
            }
            if part.type == .point {
                // A disc. Its size is counted over the whole height of the picture, and so are its least and its most.
                let big = simd_length(SIMD3(sight.columns.0.y, sight.columns.1.y, sight.columns.2.y)) * h
                for i in list where sides(clip[Int(i)]) & 3 == 0 {
                    let p = onScreen(clip[Int(i)]), r = max(0.5, max(Float(part.least) * pixel, min(Float(part.most) * pixel, Float(part.size) * big * p.w)) / 2), n = max(4, min(32, Int(r * 4)))
                    let rim = (0..<n).map { k in let a = (Float(k) + 0.5) / Float(n) * 2 * .pi; return put(i, o(p, SIMD2(cos(a), sin(a)) * r)) }
                    for k in 2..<n { to.corners.append(SIMD3(rim[0], rim[k - 1], rim[k])) }
                }
            }
            self = to
        } else {
            at = [V4](repeating: V4(), count: clip.count)
            clip.withUnsafeBufferPointer { c in at.withUnsafeMutableBufferPointer { a in for i in 0..<c.count { a[i] = onScreen(c[i]) } } }
        }
        guard !corners.isEmpty else { return nil }
        var l = Float.infinity, g = -Float.infinity
        for t in corners { for i in [t.x, t.y, t.z] { let y = at[Int(i)].y; l = min(l, y); g = max(g, y) } }
        (low, high) = (max(0, Int(max(-1, l))), min(tall, Int(min(h, g)) + 1))
        if low >= high { return nil }
    }
    init() {}
}

/// A triangle on the screen: for each row the px that it covers, and what lies between its corners.
struct Patch {
    // Places are counted in parts of 1/256 px, so that two triangles that meet leave nothing out and nothing is painted twice.
    private var ax = (0, 0, 0), ay = (0, 0, 0), dx = (0, 0, 0), dy = (0, 0, 0)
    private(set) var top = 0, bottom = 0, turns = false
    private var x0: Float = 0, y0: Float = 0
    private(set) var depth = V3(), one = V3(), two = V3()

    /// Nil where nothing of it is there, or the side that is seen isn't wanted.
    init?(_ a: V4, _ b: V4, _ c: V4, culls: SCNCullMode?, flips: Bool) {
        @inline(__always) func fix(_ v: Float) -> Int { Int((v * 256).rounded(.toNearestOrAwayFromZero)) }
        var p = (fix(a.x), fix(a.y)), q = (fix(b.x), fix(b.y)), r = (fix(c.x), fix(c.y))
        let area = (q.0 - p.0) * (r.1 - p.1) - (q.1 - p.1) * (r.0 - p.0)
        if area == 0 { return nil }
        // Counted against the clock it's the front; the screen goes down.
        let front = (area < 0) != flips
        if let culls, front == (culls == .front) { return nil }
        turns = !front
        let (x1, y1, x2, y2) = (Float(q.0 - p.0) / 256, Float(q.1 - p.1) / 256, Float(r.0 - p.0) / 256, Float(r.1 - p.1) / 256), k = 1 / (x1 * y2 - x2 * y1)
        (x0, y0) = (Float(p.0) / 256, Float(p.1) / 256)
        // The shares of the second and the third corner, and the depth, each as what it is at the first corner and what a px across and down adds.
        one = V3(0, y2 * k, -x2 * k)
        two = V3(0, -y1 * k, x1 * k)
        depth = V3(a.z, 0, 0) + one * (b.z - a.z) + two * (c.z - a.z)
        if area > 0 { swap(&q, &r) }
        (ax, ay) = ((p.0, q.0, r.0), (p.1, q.1, r.1))
        (dx, dy) = ((q.0 - p.0, r.0 - q.0, p.0 - r.0), (q.1 - p.1, r.1 - q.1, p.1 - r.1))
        top = min(p.1, q.1, r.1) >> 8; bottom = (max(p.1, q.1, r.1) + 255) >> 8
    }
    /// The px of a row whose sample at (`sx`, `sy`) in parts of 1/256 lies inside: from the first up to before the second.
    @inline(__always) func row(_ y: Int, _ sx: Int, _ sy: Int, _ wide: Int) -> (Int, Int) {
        var l = 0, r = wide
        let py = y * 256 + sy
        @inline(__always) func edge(_ ax: Int, _ ay: Int, _ dx: Int, _ dy: Int) {
            // Inside is where dy · (x - ax) - dx · (py - ay) > 0; on the line itself only for an edge at the top or at the left.
            let c = -dx * (py - ay) + dy * (sx - ax), least = dy > 0 || dy == 0 && dx < 0 ? 0 : 1
            if dy == 0 { if c < least { r = 0 }; return }
            let s = dy * 256
            if s > 0 { let n = least - c; let q = n > 0 ? (n + s - 1) / s : -(-n / s); if q > l { l = q } }
            else { let n = c - least; let q = n >= 0 ? n / -s + 1 : -((-n + -s - 1) / -s) + 1; if q < r { r = q } }
        }
        edge(ax.0, ay.0, dx.0, dy.0); edge(ax.1, ay.1, dx.1, dy.1); edge(ax.2, ay.2, dx.2, dy.2)
        return (l, r)
    }
    @inline(__always) func nearness(_ x: Float, _ y: Float) -> Float { depth.x + depth.y * (x - x0) + depth.z * (y - y0) }
    @inline(__always) func shares(_ x: Float, _ y: Float) -> (Float, Float) { (one.y * (x - x0) + one.z * (y - y0), two.y * (x - x0) + two.z * (y - y0)) }
}
