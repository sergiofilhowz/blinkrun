import UIKit

// The light of a whole room (`lightingEnvironment`): what comes from each side, more and more spread for surfaces that are more and more rough. All of it
// is worked out once from the picture, in small maps of the round.

final class Room {
    private let strength: Float, around: Around
    private var maps: [[V3]] = [], flat: [V3] = []
    private static let wide = 64, tall = 32, levels = 6

    static func of(_ p: SCNMaterialProperty) -> Room? {
        if p.contents == nil { return nil }
        if p.room == nil { p.room = Room(p) }
        return p.room
    }
    private init?(_ p: SCNMaterialProperty) {
        strength = Float(p.intensity)
        if let c = tint(p.contents) {
            let r = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 1)).image { g in UIColor(red: CGFloat(c.x), green: CGFloat(c.y), blue: CGFloat(c.z), alpha: 1).setFill(); g.fill(CGRect(x: 0, y: 0, width: 2, height: 1)) }
            guard let a = Around(r.cgImage) else { return nil }
            around = a
        } else { guard let a = Around(p.contents) else { return nil }; around = a }
        let w = Self.wide, h = Self.tall, n = w * h
        var ways = [V3](repeating: V3(), count: n), light = ways, parts = [Float](repeating: 0, count: n)
        for y in 0..<h { for x in 0..<w {
            let d = Self.way(Float(x) + 0.5, Float(y) + 0.5)
            ways[y * w + x] = d
            parts[y * w + x] = sin((Float(y) + 0.5) / Float(h) * .pi)
            // Four looks for each, as the picture is finer than the map.
            light[y * w + x] = (around.at(Self.way(Float(x) + 0.25, Float(y) + 0.25)) + around.at(Self.way(Float(x) + 0.75, Float(y) + 0.25)) + around.at(Self.way(Float(x) + 0.25, Float(y) + 0.75)) + around.at(Self.way(Float(x) + 0.75, Float(y) + 0.75))).xyz / 4
        } }
        func spread(_ k: (Float) -> Float) -> [V3] {
            (0..<n).map { i in
                var sum = V3(), all: Float = 0
                for j in 0..<n { let c = simd_dot(ways[i], ways[j]); if c > 0 { let w = k(c) * parts[j]; sum += light[j] * w; all += w } }
                return sum / max(1e-9, all)
            }
        }
        flat = spread { $0 }
        maps = (1..<Self.levels).map { l in
            let r = Float(l) / Float(Self.levels - 1), a2 = r * r * r * r
            // Seen straight on: the half way between lies at half the angle.
            return spread { c in let h2 = (1 + c) / 2, d = h2 * (a2 - 1) + 1; return a2 / (d * d) * c }
        }
    }
    private static func way(_ x: Float, _ y: Float) -> V3 { let a = (x / Float(wide) - 0.5) * 2 * .pi, b = y / Float(tall) * .pi; return V3(sin(a) * sin(b), cos(b), -cos(a) * sin(b)) }
    private func at(_ map: [V3], _ d: V3) -> V3 {
        let w = Self.wide, h = Self.tall, x = (0.5 + atan2(d.x, -d.z) / (2 * .pi)) * Float(w) - 0.5, y = acos(max(-1, min(1, d.y))) / .pi * Float(h) - 0.5, i = Int(x.rounded(.down)), j = Int(y.rounded(.down)), a = x - Float(i), b = y - Float(j)
        func t(_ i: Int, _ j: Int) -> V3 { map[max(0, min(h - 1, j)) * w + ((i % w) + w) % w] }
        let up = t(i, j) + (t(i + 1, j) - t(i, j)) * a, low = t(i, j + 1) + (t(i + 1, j + 1) - t(i, j + 1)) * a
        return up + (low - up) * b
    }
    /// The light that falls on a surface from its whole side.
    func spread(_ n: V3) -> V3 { at(flat, n) * strength }
    /// What a surface gives back of it.
    func light(_ n: V3, _ v: V3, _ nv: Float, _ rough: Float, _ own: V3, _ under: V3) -> V3 {
        let r = simd_normalize(simd_reflect(-v, n)), l = rough * Float(Self.levels - 1), i = min(Self.levels - 2, Int(l)), low = i == 0 ? around.at(r).xyz : at(maps[i - 1], r), shine = low + (at(maps[i], r) - low) * (l - Float(i))
        // What small mirrors keep to themselves, as it is usually put into two numbers.
        let c = V4(-1, -0.0275, -0.572, 0.022) * rough + V4(1, 0.0425, 1.04, -0.04), a = min(c.x * c.x, exp2(-9.28 * nv)) * c.x + c.y, x = -1.04 * a + c.z, y = 1.04 * a + c.w
        return (under * at(flat, n) + shine * (own * x + V3(y, y, y))) * strength
    }
}
