import UIKit

// Goes over a scene and paints it. What is solid comes first and what is clear after it, the farthest first, as on any screen with a depth.

final class Brush {
    private struct Piece { let spots: Spots, coat: Coat, lamps: [Lamp], flips: Bool, order: Int, far: Float, number: Int }
    private var pieces: [Piece] = [], lamps: [Lamp] = []
    private let wide: Int, tall: Int, samples: [SIMD2<Int>], stage: Stage, scene: SCNScene, sight: Sight, both: M4, at: V3, ways: [V3]
    private let fog: (V3, Float, Float, Float)?, isLit: Bool, room: Room?
    private(set) var data = Data()

    init(_ stage: Stage, _ scene: SCNScene, _ wide: Int, _ tall: Int, _ ground: UIColor?, _ count: Int) {
        (self.stage, self.scene, self.wide, self.tall) = (stage, scene, wide, tall)
        samples = count >= 4 ? [SIMD2(96, 32), SIMD2(224, 96), SIMD2(32, 160), SIMD2(160, 224)] : count >= 2 ? [SIMD2(192, 192), SIMD2(64, 64)] : [SIMD2(128, 128)]
        sight = stage.sight()
        if let a = sight.camera?.asks { unready(a) }
        // The nearest is 1 and the farthest 0: that way what is far away keeps its order.
        let c = sight.lens.columns
        func near(_ v: V4) -> V4 { V4(v.x, v.y, (v.w - v.z) / 2, v.w) }
        both = Mat.then(sight.view, M4(near(c.0), near(c.1), near(c.2), near(c.3)))
        at = Mat.point(sight.eye, V3())
        ways = [Mat.way(sight.eye, V3(1, 0, 0)), Mat.way(sight.eye, V3(0, 1, 0)), Mat.way(sight.eye, V3(0, 0, -1))]
        fog = scene.fogEndDistance > 0 ? (Tone.linear(tint(scene.fogColor) ?? V4(1, 1, 1, 1)).xyz, Float(scene.fogStartDistance), Float(scene.fogEndDistance), Float(scene.fogDensityExponent)) : nil
        room = Room.of(scene.lightingEnvironment)
        var found: [Lamp] = []
        scene.rootNode.walk { n, _ in if let l = n.light, let w = Lamp(l, n) { found.append(w); if l.castsShadow, l.type == .directional || l.type == .spot { found[found.count - 1].shadow = Brush.shadow(l, n, scene, stage) } } }
        if found.isEmpty, stage.lightsUp { found = [Lamp(from: sight.eye)] }
        lamps = found
        isLit = !found.isEmpty || room != nil
        let cameraMask = sight.camera?.categoryBitMask ?? -1, pixel = Float(stage.size.height > 0 ? CGFloat(tall) / stage.size.height : 1)
        scene.rootNode.walk { n, opacity in
            guard opacity > 0, n.categoryBitMask & cameraMask != 0, let g = n.geometry else { return }
            let m = n.shownWorld, mesh = g.shownMesh(n, far: simd_length(Mat.point(m, V3()) - self.at)), middle = Mat.of(self.both, V4(Mat.point(m, (mesh.low + mesh.high) / 2), 1)).w
            for (i, p) in mesh.parts.enumerated() {
                let coat = Coat(g.materials.isEmpty ? SCNMaterial() : g.materials[i % g.materials.count], opacity)
                guard let s = Spots(mesh, p, m, self.both, wide, tall, all: true, lines: coat.fill == .lines, pixel: pixel) else { continue }
                self.pieces.append(Piece(spots: s, coat: coat, lamps: found.filter { $0.mask & n.categoryBitMask != 0 }, flips: simd_determinant(m) < 0, order: n.renderingOrder, far: middle, number: self.pieces.count))
            }
        }
        pieces.sort { a, b in
            if a.order != b.order { return a.order < b.order }
            if a.coat.isClear != b.coat.isClear { return b.coat.isClear }
            return a.coat.isClear && a.far != b.far ? a.far > b.far : a.number < b.number
        }
        paint(ground)
    }

    private func paint(_ ground: UIColor?) {
        let rows = 64, n = samples.count
        var light = [V4](repeating: V4(), count: wide * rows * n), depth = [Float](repeating: 0, count: wide * rows * n), out = [UInt8](repeating: 0, count: wide * tall * 4)
        let back = Ground(scene.background, ground, wide, tall, sight)
        for top in stride(from: 0, to: tall, by: rows) {
            let end = min(tall, top + rows)
            light.withUnsafeMutableBufferPointer { l in depth.withUnsafeMutableBufferPointer { d in
                for i in d.indices { d[i] = 0 }
                for y in top..<end { for x in 0..<wide { let c = back.at(x, y); for s in 0..<n { l[((y - top) * wide + x) * n + s] = c } } }
                for p in pieces where p.spots.low < end && p.spots.high > top { lay(p, top, end, l, d) }
                out.withUnsafeMutableBufferPointer { o in
                    Tone.byte.withUnsafeBufferPointer { t in
                        for i in 0..<(end - top) * wide {
                            var c = l[i * n]
                            if n > 1 { for s in 1..<n { c += l[i * n + s] }; c /= Float(n) }
                            c = simd_clamp(c, V4(), V4(1, 1, 1, 1))
                            let j = (top * wide + i) * 4
                            if c.w >= 1 { (o[j], o[j + 1], o[j + 2], o[j + 3]) = (t[Int(c.x * 65_535 + 0.5)], t[Int(c.y * 65_535 + 0.5)], t[Int(c.z * 65_535 + 0.5)], 255); continue }
                            if c.w <= 0 { continue }
                            // Whoever lays it over something multiplies the bytes, and not the light.
                            let b = simd_clamp(c / c.w, V4(), V4(1, 1, 1, 1)) * 65_535 + V4(0.5, 0.5, 0.5, 0.5)
                            @inline(__always) func part(_ v: Float) -> UInt8 { UInt8(Float(t[Int(v)]) * c.w + 0.5) }
                            (o[j], o[j + 1], o[j + 2], o[j + 3]) = (part(b.x), part(b.y), part(b.z), UInt8(c.w * 255 + 0.5))
                        }
                    }
                }
            } }
        }
        data = Data(out)
    }

    /// Lays the rows from `top` to `end` of something down.
    private func lay(_ p: Piece, _ top: Int, _ end: Int, _ light: UnsafeMutableBufferPointer<V4>, _ depth: UnsafeMutableBufferPointer<Float>) {
        let s = p.spots, coat = p.coat, n = samples.count, hasColors = !s.colors.isEmpty, hasNormals = !s.normals.isEmpty, first = s.maps.first.map { !$0.isEmpty } ?? false, second = s.maps.count > 1 && !s.maps[1].isEmpty
        let lines = coat.fill == .lines, steps = coat.hasMips
        var row = [(Int, Int)](repeating: (0, 0), count: n)
        for t in s.corners {
            let (i, j, k) = (Int(t.x), Int(t.y), Int(t.z)), a = s.at[i], b = s.at[j], c = s.at[k]
            guard max(a.y, b.y, c.y) >= Float(top) - 1, min(a.y, b.y, c.y) <= Float(end) + 1, let patch = Patch(a, b, c, culls: lines ? nil : coat.culls, flips: p.flips) else { continue }
            let (wa, wb, wc) = (s.world[i], s.world[j], s.world[k])
            var flat = V3(), across: (V3, V3)?
            if !hasNormals { flat = simd_normalize(simd_cross(wb - wa, wc - wa)); if p.flips { flat = -flat } }
            if coat.normal != nil, first {
                // Along the picture's width and height, for a picture that says how a surface bends.
                let u = s.maps[0][j] - s.maps[0][i], v = s.maps[0][k] - s.maps[0][i], d = u.x * v.y - v.x * u.y
                if d != 0 { across = (((wb - wa) * v.y - (wc - wa) * u.y) / d, ((wc - wa) * u.x - (wb - wa) * v.x) / d) }
            }
            for y in max(top, patch.top)..<max(max(top, patch.top), min(end, patch.bottom)) {
                var l = wide, r = 0
                for q in 0..<n { let one = patch.row(y, samples[q].x, samples[q].y, wide); row[q] = one; if one.0 < one.1 { l = min(l, one.0); r = max(r, one.1) } }
                guard l < r else { continue }
                for x in l..<r {
                    var seen = 0
                    let at = ((y - top) * wide + x) * n
                    for q in 0..<n where x >= row[q].0 && x < row[q].1 {
                        let z = patch.nearness(Float(x) + Float(samples[q].x) / 256, Float(y) + Float(samples[q].y) / 256)
                        if !coat.reads || z >= depth[at + q] { seen |= 1 << q; if coat.writes { depth[at + q] = z } }
                    }
                    if seen == 0 { continue }
                    let (fx, fy) = (Float(x) + 0.5, Float(y) + 0.5)
                    @inline(__always) func parts(_ x: Float, _ y: Float) -> V3 { let (v, w) = patch.shares(x, y), e = V3((1 - v - w) * a.w, v * b.w, w * c.w); return e / (e.x + e.y + e.z) }
                    let e = parts(fx, fy)
                    var look = Look(at: wa * e.x + wb * e.y + wc * e.z, normal: flat)
                    if hasNormals { look.normal = simd_normalize(s.normals[i] * e.x + s.normals[j] * e.y + s.normals[k] * e.z) }
                    if patch.turns { look.normal = -look.normal }
                    if hasColors { look.color = s.colors[i] * e.x + s.colors[j] * e.y + s.colors[k] * e.z }
                    if first { look.one = s.maps[0][i] * e.x + s.maps[0][j] * e.y + s.maps[0][k] * e.z }
                    look.two = second ? s.maps[1][i] * e.x + s.maps[1][j] * e.y + s.maps[1][k] * e.z : look.one
                    look.across = across
                    if steps, first {
                        let f = parts(fx + 1, fy), g = parts(fx, fy + 1)
                        look.step = max(simd_length(s.maps[0][i] * f.x + s.maps[0][j] * f.y + s.maps[0][k] * f.z - look.one), simd_length(s.maps[0][i] * g.x + s.maps[0][j] * g.y + s.maps[0][k] * g.z - look.one))
                    }
                    let c = shade(look, coat, p.lamps)
                    for q in 0..<n where seen & (1 << q) != 0 { light[at + q] = mixed(c, light[at + q], coat) }
                }
            }
        }
    }

    @inline(__always) private func mixed(_ c: V4, _ under: V4, _ coat: Coat) -> V4 {
        var v: V4
        switch coat.blend {
        case .alpha: v = c + under * (1 - c.w)
        case .add: v = c + under
        case .subtract: v = under - c
        case .multiply: v = c * under
        case .screen: v = c + under * (V4(1, 1, 1, 1) - c)
        case .replace: v = c
        case .max: v = pointwiseMax(c, under)
        }
        // A screen holds nothing darker than black and nothing brighter than white.
        v = simd_clamp(v, V4(), V4(1, 1, 1, 1))
        if coat.mask != .all { v = V4(coat.mask.contains(.red) ? v.x : under.x, coat.mask.contains(.green) ? v.y : under.y, coat.mask.contains(.blue) ? v.z : under.z, coat.mask.contains(.alpha) ? v.w : under.w) }
        return v
    }

    /// What is known of a place on a surface.
    struct Look {
        var at: V3, normal: V3, color = V4(1, 1, 1, 1), one = SIMD2<Float>(), two = SIMD2<Float>(), step: Float = 0, across: (V3, V3)?
        init(at: V3, normal: V3) { (self.at, self.normal) = (at, normal) }
        @inline(__always) func of(_ s: Source) -> V4 { s.at(s.channel == 0 ? one : two, step) }
        @inline(__always) func of(_ s: Source?, _ rest: V4) -> V4 { s.map { let c = of($0); return $0.strength == 1 ? c : V4(c.xyz * $0.strength, c.w) } ?? rest }
    }

    /// The light that a place sends here, multiplied by how much of it there is.
    private func shade(_ look: Look, _ coat: Coat, _ lamps: [Lamp]) -> V4 {
        var n = look.normal
        let v = simd_normalize(sight.lens.columns.3.w == 1 ? V3() - ways[2] : at - look.at)
        if let map = coat.normal, let (t, b) = look.across {
            let c = look.of(map).xyz * 2 - V3(1, 1, 1), x = simd_normalize(t - n * simd_dot(n, t)), y = simd_dot(simd_cross(n, x), b) < 0 ? simd_cross(n, x) : -simd_cross(n, x)
            n = simd_normalize(x * (c.x * coat.normalStrength) + y * (c.y * coat.normalStrength) + n * c.z)
        }
        var skin = look.of(coat.diffuse, V4()) * look.color, alpha = coat.opacity * skin.w
        if skin.w > 0, skin.w < 1 { skin = V4(skin.xyz / skin.w, 1) }
        var color = V3()
        let base = skin.xyz
        switch coat.model {
        case .shadow:
            var k: Float = 0
            for l in lamps { if let s = l.shadow { k = max(k, s.at(look.at) * s.color.w) } }
            return V4(0, 0, 0, k * coat.opacity)
        case .constant: color = base
        case .physical: color = physical(look, coat, lamps, n, v, base)
        default:
            if !isLit { color = base; break }
            var around = V3(), spread = V3(), shine = V3()
            for l in lamps {
                if l.kind == .around { around += l.color; continue }
                let (w, k) = l.reach(look.at)
                if k <= 0 { continue }
                var c = l.color * k
                if let s = l.shadow { let d = s.at(look.at) * s.color.w; c = c * (1 - d) }
                let face = simd_dot(n, w)
                spread += c * max(0, face)
                if coat.specular != nil, coat.model != .lambert {
                    let x = coat.model == .phong ? max(0, simd_dot(simd_reflect(-w, n), v)) : max(0, simd_dot(n, simd_normalize(w + v)))
                    if x > 0 { shine += c * pow(x, coat.shininess) }
                }
            }
            if let o = coat.occlusion { around = around * look.of(o, V4(1, 1, 1, 1)).xyz }
            if let room { around += room.spread(n) }
            color = coat.ambient.map { base * spread + look.of($0, V4()).xyz * around } ?? base * (spread + around)
            if let s = coat.specular { color += shine * look.of(s, V4()).xyz }
            if let s = coat.shines { color += base * look.of(s, V4()).xyz }
        }
        if let r = coat.reflective {
            let way = simd_reflect(-v, n), edge = coat.fresnel > 0 ? pow(1 - max(0, simd_dot(n, v)), coat.fresnel) : 1
            color += (coat.around.map { $0.at(way).xyz * r.strength } ?? r.at(ball(way), 0).xyz * r.strength) * edge
        }
        if let s = coat.emission { color += look.of(s, V4()).xyz }
        if let s = coat.multiply { color = color * look.of(s, V4(1, 1, 1, 1)).xyz }
        if let s = coat.transparent {
            let c = look.of(s, V4(1, 1, 1, 1))
            switch coat.mode { case .rgbZero: alpha *= 1 - (0.212671 * c.x + 0.715160 * c.y + 0.072169 * c.z); default: alpha *= c.w }
        }
        if let (c, near, far, power) = fog {
            let d = simd_dot(look.at - at, ways[2]), k = max(0, min(1, (d - near) / max(1e-6, far - near)))
            color += (c - color) * (power == 1 ? k : pow(k, power))
        }
        return V4(color * alpha, alpha)
    }
    /// Where a flat picture of a shining ball has what lies in that way.
    private func ball(_ r: V3) -> SIMD2<Float> {
        let e = V3(simd_dot(r, ways[0]), simd_dot(r, ways[1]), -simd_dot(r, ways[2])), m = 2 * simd_length(e + V3(0, 0, 1))
        return m > 0 ? SIMD2(e.x / m + 0.5, 0.5 - e.y / m) : SIMD2(0.5, 0.5)
    }

    /// Small mirrors that lie as rough as a surface is, and below them what it spreads.
    private func physical(_ look: Look, _ coat: Coat, _ lamps: [Lamp], _ n: V3, _ v: V3, _ base: V3) -> V3 {
        let metal = max(0, min(1, look.of(coat.metalness, V4()).x)), rough = max(0, min(1, look.of(coat.roughness, V4(0.5, 0, 0, 1)).x)), a = max(0.002, rough * rough), a2 = a * a
        let own = V3(0.04, 0.04, 0.04) * (1 - metal) + base * metal, under = base * (1 - metal), nv = max(1e-4, simd_dot(n, v)), dim = look.of(coat.occlusion, V4(1, 1, 1, 1)).x
        var out = V3()
        for l in lamps {
            if l.kind == .around { out += under * l.color * dim; continue }
            let (w, k) = l.reach(look.at), nl = simd_dot(n, w)
            if k <= 0 || nl <= 0 { continue }
            var c = l.color * k * nl
            if let s = l.shadow { c = c * (1 - s.at(look.at) * s.color.w) }
            let h = simd_normalize(w + v), nh = max(0, simd_dot(n, h)), vh = max(0, simd_dot(v, h)), d = nh * nh * (a2 - 1) + 1
            let many = a2 / (.pi * d * d), hide = 0.5 / (nl * (nv * nv * (1 - a2) + a2).squareRoot() + nv * (nl * nl * (1 - a2) + a2).squareRoot())
            let f = own + (V3(1, 1, 1) - own) * pow(1 - vh, 5)
            out += c * (under + f * (many * hide * .pi))
        }
        if let room { out += room.light(n, v, nv, rough, own, under) * dim }
        return out
    }

    private static func shadow(_ l: SCNLight, _ n: SCNNode, _ scene: SCNScene, _ stage: Stage) -> Shadow? {
        let (p, q, _) = Mat.parts(n.shownWorld), view = Mat.back(Mat.made(p, q, V3(1, 1, 1))), size = l.shadowMapSize.width > 0 ? Int(l.shadowMapSize.width) : 1024
        var lens: M4
        let b = Mat.box(scene.rootNode.shownBox(), view)
        if l.type == .directional {
            let (low, high) = l.automaticallyAdjustsShadowProjection ? b : (V3(-Float(l.orthographicScale), -Float(l.orthographicScale), -Float(l.zFar)), V3(Float(l.orthographicScale), Float(l.orthographicScale), -Float(l.zNear)))
            let s = pointwiseMax(high - low, V3(1e-4, 1e-4, 1e-4)), m = (high + low) / 2
            lens = M4(V4(2 / s.x, 0, 0, 0), V4(0, 2 / s.y, 0, 0), V4(0, 0, 1 / s.z, 0), V4(-2 * m.x / s.x, -2 * m.y / s.y, -low.z / s.z, 1))
        } else {
            let near = Float(l.zNear), far = Float(l.zFar), t = 1 / tan(max(0.01, Float(l.spotOuterAngle)) * .pi / 360)
            lens = M4(V4(t, 0, 0, 0), V4(0, t, 0, 0), V4(0, 0, near / (far - near), -1), V4(0, 0, far * near / (far - near), 0))
        }
        let s = Shadow(Mat.then(view, lens), size, l)
        scene.rootNode.walk { n, opacity in
            guard opacity > 0, n.castsShadow, n.categoryBitMask & l.categoryBitMask != 0, let g = n.geometry else { return }
            let m = n.shownWorld, mesh = g.shownMesh(n, far: 0), flips = simd_determinant(m) < 0
            for (i, p) in mesh.parts.enumerated() {
                let w = g.materials.isEmpty ? nil : g.materials[i % g.materials.count]
                guard w?.writesToDepthBuffer != false, let t = Spots(mesh, p, m, s.m, size, size, all: false, lines: false) else { continue }
                let culls: SCNCullMode? = w?.isDoubleSided == true ? nil : w?.cullMode ?? .back
                s.depth.withUnsafeMutableBufferPointer { d in
                    for c in t.corners {
                        guard let patch = Patch(t.at[Int(c.x)], t.at[Int(c.y)], t.at[Int(c.z)], culls: culls, flips: flips) else { continue }
                        for y in max(0, patch.top)..<max(max(0, patch.top), min(size, patch.bottom)) {
                            let (l, r) = patch.row(y, 128, 128, size)
                            if l < r { for x in l..<r { let z = patch.nearness(Float(x) + 0.5, Float(y) + 0.5); if z > d[y * size + x] { d[y * size + x] = z } } }
                        }
                    }
                }
            }
        }
        return s
    }
}
extension Coat {
    var hasMips: Bool { [diffuse, specular, emission, transparent, reflective, multiply, normal, occlusion, shines, metalness, roughness, ambient].contains { ($0?.texture?.levels.count ?? 0) > 1 || $0?.how.near(true) != $0?.how.near(false) } }
}
extension SCNNode {
    /// All that is shown, each with how much of it there is.
    func walk(_ f: (SCNNode, Float) -> Void) {
        func go(_ n: SCNNode, _ o: Float) { if n.isHidden { return }; let o = o * Float(n.opacity); f(n, o); for k in n.childNodes { go(k, o) } }
        go(self, 1)
    }
}
extension SCNGeometry {
    func shownMesh(_ n: SCNNode, far: Float) -> Mesh {
        if let all = levelsOfDetail, !all.isEmpty { if let l = all.filter({ $0.worldSpaceDistance > 0 && CGFloat(far) >= $0.worldSpaceDistance }).max(by: { $0.worldSpaceDistance < $1.worldSpaceDistance }), let g = l.geometry { return g.ready } }
        return n.morpher.map { $0.mixed(ready) } ?? ready
    }
}

/// What lies behind a scene.
struct Ground {
    private let plain: V4, picture: Texture?, around: Around?, sight: Sight, wide: Float, tall: Float, x: V3, y: V3, z: V3
    init(_ p: SCNMaterialProperty, _ rest: UIColor?, _ w: Int, _ h: Int, _ sight: Sight) {
        (self.sight, wide, tall) = (sight, Float(w), Float(h))
        let c = tint(p.contents ?? rest).map { Tone.linear($0) } ?? V4()
        plain = V4(c.xyz * c.w, c.w)
        let a = p.contents == nil || tint(p.contents) != nil ? nil : Around(p.contents)
        around = a
        picture = a == nil && p.contents != nil && tint(p.contents) == nil ? Source(p)?.texture : nil
        let back = sight.lens.inverse, e = sight.eye
        func way(_ x: Float, _ y: Float) -> V3 { let q = Mat.of(back, V4(x, y, 1, 1)); return Mat.way(e, q.xyz / q.w) }
        z = way(-1, 1); x = way(1, 1) - z; y = way(-1, -1) - z
    }
    @inline(__always) func at(_ i: Int, _ j: Int) -> V4 {
        if around == nil && picture == nil { return plain }
        let u = (Float(i) + 0.5) / wide, v = (Float(j) + 0.5) / tall
        if let around { return around.at(z + x * u + y * v) }
        return picture!.at(u, v, 0, Texture.How())
    }
}
