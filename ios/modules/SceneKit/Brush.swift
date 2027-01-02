import UIKit

// Goes over a scene and paints it. What is solid comes first and what is clear after it, the farthest first, as on any screen with a depth.

final class Brush {
    private struct Piece { let spots: Spots, coat: Coat, lamps: [Lamp], flips: Bool, order: Int, far: Float, number: Int, isFloor: Bool, pond: (Texture, Float)? }
    /// A floor that shines shows the scene once more, seen from as far below it. What is under it isn't there, nor what is behind everything, and what is high above it may fade.
    private struct Mirror { let up: V3, low: Float, start: Float, end: Float, lamps: [Lamp], mask: Int }
    private var pieces: [Piece] = [], lamps: [Lamp] = []
    private let wide: Int, tall: Int, samples: [SIMD2<Int>], stage: Stage, scene: SCNScene, sight: Sight, both: M4, at: V3, ways: [V3]
    private let mirror: Mirror?, fog: (V3, Float, Float, Float)?, isLit: Bool, room: Room?, exposure: Float?, lens: Lens?
    private(set) var data = Data()

    convenience init(_ stage: Stage, _ scene: SCNScene, _ wide: Int, _ tall: Int, _ ground: UIColor?, _ count: Int) { self.init(stage, scene, wide, tall, ground, count, stage.sight(), nil) }
    private init(_ stage: Stage, _ scene: SCNScene, _ wide: Int, _ tall: Int, _ ground: UIColor?, _ count: Int, _ sight: Sight, _ mirror: Mirror?) {
        (self.stage, self.scene, self.wide, self.tall, self.sight, self.mirror) = (stage, scene, wide, tall, sight, mirror)
        samples = count >= 4 ? [SIMD2(96, 32), SIMD2(224, 96), SIMD2(32, 160), SIMD2(160, 224)]  : [SIMD2(128, 128)]
        if let a = sight.camera?.asks { unready(a) }
        // The nearest is 1 and the farthest 0: that way what is far away keeps its order.
        let c = sight.lens.columns
        func near(_ v: V4) -> V4 { V4(v.x, v.y, (v.w - v.z) / 2, v.w) }
        both = Mat.then(sight.view, M4(near(c.0), near(c.1), near(c.2), near(c.3)))
        at = Mat.point(sight.eye, V3())
        ways = [Mat.way(sight.eye, V3(1, 0, 0)), Mat.way(sight.eye, V3(0, 1, 0)), Mat.way(sight.eye, V3(0, 0, -1))]
        fog = scene.fogEndDistance > 0 ? (Tone.linear(tint(scene.fogColor) ?? V4(1, 1, 1, 1)).xyz, Float(scene.fogStartDistance), Float(scene.fogEndDistance), Float(scene.fogDensityExponent)) : nil
        room = Room.of(scene.lightingEnvironment)
        var found = mirror?.lamps ?? []
        if mirror == nil { scene.rootNode.walk { n, _ in if let l = n.light, let w = Lamp(l, n) { found.append(w); if l.castsShadow, l.type != .ambient { found[found.count - 1].shadow = Brush.shadow(l, n, scene) } } } }
        // Light from everywhere alone isn't any that shows a shape.
        if mirror == nil, stage.lightsUp, !found.contains(where: { $0.kind != .around }) { found.append(Lamp(from: sight.eye)) }
        lamps = found
        isLit = found.contains { $0.kind != .around }
        exposure = sight.camera.flatMap { $0.wantsHDR ? exp2(Float($0.exposureOffset)) : nil }
        lens = mirror == nil ? sight.camera.flatMap(Lens.init) : nil
        let cameraMask = sight.camera?.categoryBitMask ?? -1, pixel = Float(stage.size.height > 0 ? CGFloat(tall) / stage.size.height : 1)
        scene.rootNode.walk { n, opacity in
            guard opacity > 0, n.categoryBitMask & cameraMask & (mirror?.mask ?? -1) != 0, let g = n.geometry else { return }
            let m = n.shownWorld, floor = g as? SCNFloor, pond = floor.flatMap { $0.reflectivity > 0 && mirror == nil ? self.mirrored($0, m, found, ground) : nil }
            if floor != nil, mirror != nil { return }
            let mesh = g.shownMesh(n, far: simd_length(Mat.point(m, V3()) - self.at)), middle = Mat.of(self.both, V4(Mat.point(m, (mesh.low + mesh.high) / 2), 1)).w
            for (i, p) in mesh.parts.enumerated() {
                let coat = Coat(g.materials.isEmpty ? SCNMaterial() : g.materials[i % g.materials.count], opacity, repeats: floor != nil)
                guard let s = Spots(mesh, p, m, self.both, wide, tall, all: true, lines: coat.fill == .lines, pixel: pixel) else { continue }
                self.pieces.append(Piece(spots: s, coat: coat, lamps: found.filter { $0.mask & n.categoryBitMask != 0 }, flips: (simd_determinant(m) < 0) != (mirror != nil), order: n.renderingOrder, far: middle, number: self.pieces.count, isFloor: floor != nil, pond: pond))
            }
        }
        pieces.sort { a, b in
            if a.order != b.order { return a.order < b.order }
            if a.coat.isClear != b.coat.isClear { return b.coat.isClear }
            return a.coat.isClear && a.far != b.far ? a.far > b.far : a.number < b.number
        }
        paint(ground)
    }

    private func mirrored(_ f: SCNFloor, _ m: M4, _ lamps: [Lamp], _ ground: UIColor?) -> (Texture, Float)? {
        let up = simd_normalize(Mat.way(m, V3(0, 1, 0))), low = simd_dot(up, Mat.point(m, V3())), k = Float(f.reflectionResolutionScaleFactor)
        guard k > 0 else { return nil }
        func turned(_ v: V3, _ w: Float) -> V4 { V4(v - up * (2 * (simd_dot(v, up) - w * low)), w) }
        let e = sight.eye.columns, eye = M4(turned(e.0.xyz, 0), turned(e.1.xyz, 0), turned(e.2.xyz, 0), turned(e.3.xyz, 1))
        let (w, h) = (max(1, Int(Float(wide) * k)), max(1, Int(Float(tall) * k)))
        let b = Brush(stage, scene, w, h, ground, 1, Sight(eye, sight.lens, sight.camera), Mirror(up: up, low: low, start: Float(f.reflectionFalloffStart), end: Float(f.reflectionFalloffEnd), lamps: lamps, mask: f.reflectionCategoryBitMask))
        return (Texture(w, h, b.data.withUnsafeBytes { Array($0.bindMemory(to: UInt32.self)) }), Float(f.reflectivity))
    }

    private func paint(_ ground: UIColor?) {
        let rows = 64, n = samples.count
        var light = [V4](repeating: V4(), count: wide * rows * n), depth = [Float](repeating: 0, count: wide * rows * n), out = [UInt8](repeating: 0, count: wide * tall * 4)
        let back = mirror == nil ? Ground(scene.background, ground, wide, tall, sight) : nil
        for top in stride(from: 0, to: tall, by: rows) {
            let end = min(tall, top + rows)
            light.withUnsafeMutableBufferPointer { l in depth.withUnsafeMutableBufferPointer { d in
                for i in d.indices { d[i] = 0 }
                for y in top..<end { for x in 0..<wide { let c = back?.at(x, y) ?? V4(); for s in 0..<n { l[((y - top) * wide + x) * n + s] = c } } }
                for p in pieces where p.spots.low < end && p.spots.high > top {
                    switch p.coat.layers {
                    case .all: lay(p, top, end, l, d, p.isFloor ? nil : p.coat.culls)
                    case .one: lay(p, top, end, l, d, p.coat.culls, onlyDepth: true); lay(p, top, end, l, d, p.coat.culls)
                    case .two: lay(p, top, end, l, d, .front); lay(p, top, end, l, d, .back)
                    }
                }
                out.withUnsafeMutableBufferPointer { o in
                    Tone.byte.withUnsafeBufferPointer { t in
                        for i in 0..<(end - top) * wide {
                            var c = l[i * n]
                            if n > 1 { for s in 1..<n { c += l[i * n + s] }; c /= Float(n) }
                            if let exposure { c = V4(c.xyz * exposure, c.w) }
                            if let lens { c = V4(lens.sees(c.xyz, (Float(i % wide) + 0.5) / Float(wide), (Float(top + i / wide) + 0.5) / Float(tall)), c.w) }
                            c = simd_clamp(c, V4(), V4(1, 1, 1, 1))
                            // It will be a picture on a floor, whose colours are whole.
                            if mirror != nil, c.w > 0 { c = V4(simd_clamp(c.xyz / c.w, V3(), V3(1, 1, 1)), c.w) }
                            let j = (top * wide + i) * 4
                            // Whoever lays it over something takes the bytes as they are.
                            (o[j], o[j + 1], o[j + 2], o[j + 3]) = (t[Int(c.x * 65_535 + 0.5)], t[Int(c.y * 65_535 + 0.5)], t[Int(c.z * 65_535 + 0.5)], UInt8(c.w * 255 + 0.5))
                        }
                    }
                }
            } }
        }
        data = Data(out)
    }

    /// Lays the rows from `top` to `end` of something down.
    private func lay(_ p: Piece, _ top: Int, _ end: Int, _ light: UnsafeMutableBufferPointer<V4>, _ depth: UnsafeMutableBufferPointer<Float>, _ culls: SCNCullMode?, onlyDepth: Bool = false) {
        let s = p.spots, coat = p.coat, n = samples.count, hasColors = !s.colors.isEmpty, hasNormals = !s.normals.isEmpty, first = s.maps.first.map { !$0.isEmpty } ?? false, second = s.maps.count > 1 && !s.maps[1].isEmpty
        let lamps = p.lamps, lines = coat.fill == .lines, steps = coat.hasMips
        var row = [(Int, Int)](repeating: (0, 0), count: n)
        for t in s.corners {
            let (i, j, k) = (Int(t.x), Int(t.y), Int(t.z)), a = s.at[i], b = s.at[j], c = s.at[k]
            guard max(a.y, b.y, c.y) >= Float(top) - 1, min(a.y, b.y, c.y) <= Float(end) + 1, let patch = Patch(a, b, c, culls: lines || s.isThin ? nil : culls, flips: p.flips) else { continue }
            let (wa, wb, wc) = (s.world[i], s.world[j], s.world[k])
            var flat = V3(), across: (V3, V3)?, lit: ((V3, V3, V3), (V3, V3, V3), (V3, V3, V3))?
            if !hasNormals { let c = simd_cross(wb - wa, wc - wa), l = simd_length(c); flat = l > 0 ? c / (p.flips ? -l : l) : -ways[2] }
            if coat.normal != nil || coat.coatNormal != nil, first {
                // Along the picture's width and height, for a picture that says how a surface bends.
                let u = s.maps[0][j] - s.maps[0][i], v = s.maps[0][k] - s.maps[0][i], d = u.x * v.y - v.x * u.y
                if d != 0 { across = (((wb - wa) * v.y - (wc - wa) * u.y) / d, ((wc - wa) * u.x - (wb - wa) * v.x) / d) }
            }
            if coat.byCorners, coat.model != .physical {
                func corner(_ i: Int, _ p: V3) -> (V3, V3, V3) { let n = hasNormals ? simd_normalize(s.normals[i]) : flat; return self.light(p, patch.turns ? -n : n, toEye(p), coat, lamps) }
                lit = (corner(i, wa), corner(j, wb), corner(k, wc))
            }
            for y in max(top, patch.top)..<max(max(top, patch.top), min(end, patch.bottom)) {
                var l = wide, r = 0
                for q in 0..<n { let one = patch.row(y, samples[q].x, samples[q].y, wide); row[q] = one; if one.0 < one.1 { l = min(l, one.0); r = max(r, one.1) } }
                guard l < r else { continue }
                for x in l..<r {
                    var seen = 0, fade: Float = 1
                    let (fx, fy) = (Float(x) + 0.5, Float(y) + 0.5)
                    @inline(__always) func parts(_ x: Float, _ y: Float) -> V3 { let (v, w) = patch.shares(x, y), e = V3((1 - v - w) * a.w, v * b.w, w * c.w); return e / (e.x + e.y + e.z) }
                    if let mirror {
                        let e = parts(fx, fy), high = simd_dot(mirror.up, wa * e.x + wb * e.y + wc * e.z) - mirror.low
                        if high < 0 { continue }
                        if mirror.end > 0 { fade = max(0, min(1, (mirror.end - high) / max(1e-6, mirror.end - mirror.start))) }
                    }
                    let at = ((y - top) * wide + x) * n
                    for q in 0..<n where x >= row[q].0 && x < row[q].1 {
                        let z = patch.nearness(Float(x) + Float(samples[q].x) / 256, Float(y) + Float(samples[q].y) / 256)
                        if !coat.reads || z >= depth[at + q] { seen |= 1 << q; if coat.writes { depth[at + q] = z } }
                    }
                    if seen == 0 || onlyDepth { continue }
                    let e = parts(fx, fy)
                    var look = Look(at: wa * e.x + wb * e.y + wc * e.z, normal: flat)
                    if hasNormals { look.normal = simd_normalize(s.normals[i] * e.x + s.normals[j] * e.y + s.normals[k] * e.z) }
                    if patch.turns { look.normal = -look.normal }
                    if hasColors { look.color = s.colors[i] * e.x + s.colors[j] * e.y + s.colors[k] * e.z }
                    if first { look.one = s.maps[0][i] * e.x + s.maps[0][j] * e.y + s.maps[0][k] * e.z }
                    look.two = second ? s.maps[1][i] * e.x + s.maps[1][j] * e.y + s.maps[1][k] * e.z : look.one
                    look.across = across
                    let isBent = hasNormals && coat.model == .physical, f = isBent || steps && first ? parts(fx + 1, fy) : V3(), g = isBent || steps && first ? parts(fx, fy + 1) : V3()
                    if isBent {
                        // Where a surface turns much from one px to the next it shines as if it were rougher, or small lights would flicker on it: Tokuyoshi's and Kaplanyan's way.
                        func normal(_ e: V3) -> V3 { let n = simd_normalize(s.normals[i] * e.x + s.normals[j] * e.y + s.normals[k] * e.z); return patch.turns ? -n : n }
                        look.bend = min(0.18, (simd_length_squared(normal(f) - look.normal) + simd_length_squared(normal(g) - look.normal)) / .pi)
                    }
                    if steps, first {
                        look.right = s.maps[0][i] * f.x + s.maps[0][j] * f.y + s.maps[0][k] * f.z - look.one
                        look.down = s.maps[0][i] * g.x + s.maps[0][j] * g.y + s.maps[0][k] * g.z - look.one
                    }
                    if let t = lit { look.lit = (t.0.0 * e.x + t.1.0 * e.y + t.2.0 * e.z, t.0.1 * e.x + t.1.1 * e.y + t.2.1 * e.z, t.0.2 * e.x + t.1.2 * e.y + t.2.2 * e.z) }
                    if p.pond != nil { look.spot = SIMD2(fx / Float(wide), fy / Float(tall)) }
                    var c = shade(look, coat, lamps, p.pond)
                    if fade < 1 { c = c * fade }
                    for q in 0..<n where seen & (1 << q) != 0 { light[at + q] = mixed(c, light[at + q], coat) }
                }
            }
        }
    }

    @inline(__always) private func mixed(_ c: V4, _ under: V4, _ coat: Coat) -> V4 {
        var v: V4
        switch coat.blend {
        case .alpha: v = !coat.isClear ? c : c * coat.thin + under * (1 - c.w)
        case .add: v = c + under
        case .subtract: v = V4((under - c).xyz, under.w)
        case .multiply: v = c * under
        case .screen: v = c + under * (V4(1, 1, 1, 1) - c)
        case .replace: v = c
        case .max: v = pointwiseMax(c, under)
        }
        // A screen holds nothing darker than black and nothing brighter than white, if no camera works that out at the end.
        v = exposure == nil ? simd_clamp(v, V4(), V4(1, 1, 1, 1)) : pointwiseMax(v, V4())
        if coat.mask != .all { v = V4(coat.mask.contains(.red) ? v.x : under.x, coat.mask.contains(.green) ? v.y : under.y, coat.mask.contains(.blue) ? v.z : under.z, coat.mask.contains(.alpha) ? v.w : under.w) }
        return v
    }

    /// What is known of a place on a surface.
    struct Look {
        var at: V3, normal: V3, color = V4(1, 1, 1, 1), one = SIMD2<Float>(), two = SIMD2<Float>(), right = SIMD2<Float>(), down = SIMD2<Float>(), across: (V3, V3)?, lit: (V3, V3, V3)?, spot = SIMD2<Float>(), bend: Float = 0
        init(at: V3, normal: V3) { (self.at, self.normal) = (at, normal) }
        @inline(__always) func of(_ s: Source) -> V4 { s.at(s.channel == 0 ? one : two, right, down) }
        @inline(__always) func of(_ s: Source?, _ rest: V4) -> V4 { s.map { let c = of($0); return $0.strength == 1 ? c : V4(c.xyz * $0.strength, c.w) } ?? rest }
    }

    @inline(__always) private func toEye(_ p: V3) -> V3 { simd_normalize(sight.lens.columns.3.w == 1 ? V3() - ways[2] : at - p) }
    /// What comes from everywhere, what a surface spreads and what shines off it, before its own colours.
    private func light(_ p: V3, _ n: V3, _ v: V3, _ coat: Coat, _ lamps: [Lamp]) -> (V3, V3, V3) {
        var around = V3(), spread = V3(), shine = V3()
        for l in lamps {
            if l.kind == .around { around += l.color; continue }
            let (w, k) = l.reach(p)
            if k <= 0 { continue }
            var c = l.color * k
            if let s = l.shadow, !s.isLast { c = c * (1 - s.at(p) * s.color.w) }
            let face = simd_dot(n, w)
            if face <= 0 { continue }
            c = c * face
            spread += c
            if coat.specular != nil, coat.model != .lambert {
                let x = coat.model == .phong ? max(0, simd_dot(simd_reflect(-w, n), v)) : max(0, simd_dot(n, simd_normalize(w + v)))
                if x > 0 { shine += c * pow(x, coat.shininess) }
            }
        }
        // A surface that no lamp could show is as bright as it is.
        return (around, isLit ? spread : V3(1, 1, 1), shine)
    }
    /// How a surface lies where a picture says that it bends.
    private func bent(_ look: Look, _ map: Source, _ strength: Float, _ n: V3) -> V3 {
        guard let (t, b) = look.across else { return n }
        let c = look.of(map).xyz * 2 - V3(1, 1, 1), x = simd_normalize(t - n * simd_dot(n, t)), y = simd_dot(simd_cross(n, x), b) < 0 ? simd_cross(n, x) : -simd_cross(n, x)
        return simd_normalize(x * (c.x * strength) + y * (c.y * strength) + n * c.z)
    }
    /// The light that a place sends here, multiplied by how much of it there is.
    private func shade(_ look: Look, _ coat: Coat, _ lamps: [Lamp], _ pond: (Texture, Float)?) -> V4 {
        var n = look.normal
        let v = toEye(look.at)
        if let map = coat.normal { n = bent(look, map, coat.normalStrength, n) }
        let skin = look.of(coat.diffuse, V4()) * look.color
        // There is less of what a clear surface spreads, but not of what shines off it or comes from itself, unless it is one clear colour all over.
        let isThin = coat.thin > 0 && coat.thin < 1
        let base = isThin ? skin.xyz / coat.thin : skin.xyz
        var color = V3(), much = isThin ? coat.opacity * coat.thin : coat.opacity, alpha = coat.opacity * skin.w
        switch coat.model {
        case .shadow:
            var k: Float = 0
            for l in lamps { if let s = l.shadow { k = max(k, s.at(look.at) * s.color.w) } }
            return V4(0, 0, 0, k * coat.opacity)
        case .constant: color = base
        case .physical: color = physical(look, coat, lamps, n, v, base)
        default:
            let (around, spread, shine) = look.lit ?? light(look.at, n, v, coat, lamps)
            color = coat.ambient.map { base * spread + look.of($0, V4()).xyz * around } ?? base * (spread + around)
            if let s = coat.specular { color += shine * look.of(s, V4()).xyz }
            if let s = coat.shines { color += base * look.of(s, V4()).xyz }
        }
        if let r = coat.reflective {
            let way = simd_reflect(-v, n), edge = coat.fresnel > 0 ? pow(1 - max(0, simd_dot(n, v)), coat.fresnel) : 1
            color += (coat.around.map { $0.at(way).xyz * r.strength } ?? r.at(ball(way), SIMD2(), SIMD2()).xyz * r.strength) * edge
        }
        if let (t, k) = pond { let c = t.at(look.spot.x, look.spot.y, 0, Texture.How()) * k; color = color * (1 - c.w) + c.xyz }
        if let s = coat.emission { color += look.of(s, V4()).xyz }
        if let s = coat.multiply { color = color * look.of(s, V4(1, 1, 1, 1)).xyz }
        if let s = coat.transparent {
            let c = s.at(s.channel == 0 ? look.one : look.two, look.right, look.down), k = coat.mode == .rgbZero ? 1 - (0.212671 * c.x + 0.715160 * c.y + 0.072169 * c.z) : c.w
            (much, alpha) = (much * k, alpha * k)
        }
        for l in lamps { if let s = l.shadow, s.isLast { let k = s.at(look.at) * s.color.w; color += (s.color.xyz - color) * k } }
        if let (c, near, far, power) = fog {
            let d = simd_distance(look.at, at), k = max(0, min(1, (d - near) / max(1e-6, far - near)))
            color += (c - color) * (power == 1 ? k : pow(k, power))
        }
        return V4(color * much, alpha)
    }
    /// Where a flat picture of a shining ball has what lies in that way.
    private func ball(_ r: V3) -> SIMD2<Float> {
        let e = V3(simd_dot(r, ways[0]), simd_dot(r, ways[1]), -simd_dot(r, ways[2])), m = 2 * simd_length(e + V3(0, 0, 1))
        return m > 0 ? SIMD2(e.x / m + 0.5, 0.5 - e.y / m) : SIMD2(0.5, 0.5)
    }

    /// Small mirrors that lie as rough as a surface is, and below them what it spreads.
    private func physical(_ look: Look, _ coat: Coat, _ lamps: [Lamp], _ n: V3, _ v: V3, _ base: V3) -> V3 {
        let metal = max(0, min(1, look.of(coat.metalness, V4()).x)), rough = max(0, min(1, look.of(coat.roughness, V4(0.5, 0, 0, 1)).x)), a2 = min(1, pow(rough, 4) + look.bend)
        let own = V3(0.04, 0.04, 0.04) * (1 - metal) + base * metal, under = base * (1 - metal), nv = max(1e-4, simd_dot(n, v)), dim = look.of(coat.occlusion, V4(1, 1, 1, 1)).x
        // A clear coat shines by itself over all that.
        let much = coat.coat == nil ? 0 : look.of(coat.coat, V4()).x, m = much > 0 ? coat.coatNormal.map { bent(look, $0, 1, look.normal) } ?? look.normal : n, mv = max(1e-4, simd_dot(m, v)), c2 = max(1e-6, min(1, pow(look.of(coat.coatRoughness, V4()).x, 4)))
        func mirrors(_ n: V3, _ nv: Float, _ nl: Float, _ h: V3, _ a2: Float) -> Float {
            let nh = max(0, simd_dot(n, h)), d = nh * nh * (a2 - 1) + 1
            return a2 / (d * d) * 0.5 / (nl * (nv * nv * (1 - a2) + a2).squareRoot() + nv * (nl * nl * (1 - a2) + a2).squareRoot())
        }
        var out = V3()
        for l in lamps {
            if l.kind == .around { out += under * l.color; continue }
            let (w, k) = l.reach(look.at, asInWorld: true), nl = simd_dot(n, w)
            if k <= 0 || nl <= 0 { continue }
            var c = l.color * k
            if l.kind != .far { c = c * (Lamp.candelas / max(1e-6, simd_distance_squared(l.at, look.at))) }
            if let s = l.shadow, !s.isLast { c = c * (1 - s.at(look.at) * s.color.w) }
            let h = simd_normalize(w + v), edge = pow(1 - max(0, simd_dot(v, h)), 5), f = own + (V3(1, 1, 1) - own) * edge
            out += c * nl * (under + f * mirrors(n, nv, nl, h, a2))
            if much > 0 { let ml = simd_dot(m, w); if ml > 0 { out += c * (ml * much * (0.04 + 0.96 * edge) * mirrors(m, mv, ml, h, c2)) } }
        }
        if let room { out += room.light(n, v, nv, rough, own, under) * dim }
        if let s = coat.shines { out += under * look.of(s, V4()).xyz }
        return out
    }

    private static func shadow(_ l: SCNLight, _ n: SCNNode, _ scene: SCNScene) -> Shadow {
        let (p, q, _) = Mat.parts(n.shownWorld), view = Mat.back(Mat.made(p, q, V3(1, 1, 1))), size = l.shadowMapSize.width > 0 ? Int(l.shadowMapSize.width) : 1024
        let near = Float(l.zNear), far = Float(l.zFar)
        func cone(_ t: Float) -> M4 { M4(V4(t, 0, 0, 0), V4(0, t, 0, 0), V4(0, 0, near / (far - near), -1), V4(0, 0, far * near / (far - near), 0)) }
        switch l.type {
        case .directional:
            let b = Mat.box(scene.rootNode.shownBox(), view), w = Float(l.orthographicScale)
            let (low, high) = l.automaticallyAdjustsShadowProjection ? b : (V3(-w, -w, -far), V3(w, w, -near))
            let s = pointwiseMax(high - low, V3(1e-4, 1e-4, 1e-4)), m = (high + low) / 2
            return cast(Shadow(Mat.then(view, M4(V4(2 / s.x, 0, 0, 0), V4(0, 2 / s.y, 0, 0), V4(0, 0, 1 / s.z, 0), V4(-2 * m.x / s.x, -2 * m.y / s.y, -low.z / s.z, 1))), size, l), l, scene)
        case .spot: return cast(Shadow(Mat.then(view, cone(1 / tan(max(0.01, Float(l.spotOuterAngle)) * .pi / 360))), size, l), l, scene)
        default:
            let s = Shadow(M4(1), 0, l)
            s.middle = p
            s.sides = [(V3(0, 0, -1), V3(0, 1, 0), V3(-1, 0, 0)), (V3(0, 0, 1), V3(0, 1, 0), V3(1, 0, 0)), (V3(1, 0, 0), V3(0, 0, 1), V3(0, -1, 0)), (V3(1, 0, 0), V3(0, 0, -1), V3(0, 1, 0)), (V3(-1, 0, 0), V3(0, 1, 0), V3(0, 0, -1)), (V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1))].map { x, y, z in
                cast(Shadow(Mat.then(Mat.back(M4(V4(x, 0), V4(y, 0), V4(z, 0), V4(p, 1))), cone(1)), size / 2, l), l, scene)
            }
            return s
        }
    }
    /// What stands in the way of a light, seen from there.
    private static func cast(_ s: Shadow, _ l: SCNLight, _ scene: SCNScene) -> Shadow {
        let size = s.size
        scene.rootNode.walk { n, opacity in
            guard opacity > 0, n.castsShadow, n.categoryBitMask & l.categoryBitMask != 0, let g = n.geometry else { return }
            let m = n.shownWorld, mesh = g.shownMesh(n, far: 0), flips = simd_determinant(m) < 0
            for (i, p) in mesh.parts.enumerated() {
                let w = g.materials.isEmpty ? nil : g.materials[i % g.materials.count]
                guard w?.writesToDepthBuffer != false, let t = Spots(mesh, p, m, s.m, size, size, all: false, lines: false) else { continue }
                let culls: SCNCullMode? = l.forcesBackFaceCasters ? .front : w?.isDoubleSided == true ? nil : w?.cullMode ?? .back
                s.depth.withUnsafeMutableBufferPointer { d in
                    for c in t.corners {
                        guard let patch = Patch(t.at[Int(c.x)], t.at[Int(c.y)], t.at[Int(c.z)], culls: culls, flips: flips) else { continue }
                        // It stands a little further from the light than it is, the more so the more it leans, or it would be in its own shade. What an app says of that (`shadowBias`) changes nothing on an iPhone.
                        let back = Shadow.back(l) + Shadow.leans * max(abs(patch.depth.y), abs(patch.depth.z))
                        for y in max(0, patch.top)..<max(max(0, patch.top), min(size, patch.bottom)) {
                            let (l, r) = patch.row(y, 128, 128, size)
                            if l < r { for x in l..<r { let z = patch.nearness(Float(x) + 0.5, Float(y) + 0.5) - back; if z > d[y * size + x] { d[y * size + x] = z } } }
                        }
                    }
                }
            }
        }
        return s
    }
}
extension Coat {
    var hasMips: Bool { [diffuse, specular, emission, transparent, reflective, multiply, normal, occlusion, shines, metalness, roughness, ambient, coat, coatRoughness, coatNormal].contains { ($0?.texture?.levels.count ?? 0) > 1 || $0?.how.near(true) != $0?.how.near(false) } }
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

/// What a camera makes of a finished picture, px by px.
struct Lens {
    private let white: Float, saturation: Float, contrast: Float, power: Float, dark: Float
    /// Nil for one that leaves it as it is.
    init?(_ c: SCNCamera) {
        white = c.wantsHDR && c.whitePoint > 0 ? Float(c.whitePoint) : 1
        (saturation, contrast, power, dark) = (Float(c.saturation), Float(c.contrast), Float(c.vignettingPower), c.vignettingPower > 0 ? Float(c.vignettingIntensity) : 0)
        if white == 1, saturation == 1, contrast == 0, dark == 0 { return nil }
    }
    func sees(_ c: V3, _ x: Float, _ y: Float) -> V3 {
        var c = c
        // As much light as `white` is white, and what is darker keeps nearly all of its own.
        if white != 1 { c = c * (V3(1, 1, 1) + c / (white * white)) / (V3(1, 1, 1) + c) }
        if saturation != 1 { let l = simd_dot(c, V3(0.2126, 0.7152, 0.0722)); c = V3(l, l, l) + (c - V3(l, l, l)) * saturation }
        if contrast != 0 { c = simd_clamp(c, V3(), V3(1, 1, 1)); c += (c * c * (V3(3, 3, 3) - 2 * c) - c) * (contrast / 2) }
        if dark != 0 { c = c * (1 - dark * (1 - pow(16 * x * (1 - x) * y * (1 - y), power))) }
        return c
    }
}

/// What lies behind a scene.
struct Ground {
    private let plain: V4, picture: Texture?, around: Around?, sight: Sight, wide: Float, tall: Float, x: V3, y: V3, z: V3
    init(_ p: SCNMaterialProperty, _ rest: UIColor?, _ w: Int, _ h: Int, _ sight: Sight) {
        (self.sight, wide, tall) = (sight, Float(w), Float(h))
        let c = tint(p.contents ?? rest) ?? V4()
        plain = Tone.linear(c.w < 1 ? V4((c.xyz * c.w * 255).rounded(.toNearestOrAwayFromZero) / 255, c.w) : c)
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
