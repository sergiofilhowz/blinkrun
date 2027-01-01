import Foundation

/// A font file at one place of its axes, such as a weight and an optical size: how wide each glyph is there, and how much nearer
/// or farther than that two of them stand. The numbers are those of the file (`HVAR`, `avar`, `GPOS`, `GDEF`), and come out as an
/// iPhone's do; two letters that a font draws as one (`GSUB`) are still counted apart.
public final class FontCut: @unchecked Sendable {
    let file: FontFile
    /// The place itself, axis by axis.
    let key: [Double]
    private let b: [UInt8], at: [Double], lock = NSLock()
    private var wide: Store?, near: Store?, kerns: [Int] = [], pairs: [UInt32: Int] = [:]

    private func u16(_ i: Int) -> Int { i >= 0 && i + 1 < b.count ? Int(b[i]) << 8 | Int(b[i + 1]) : 0 }
    private func i16(_ i: Int) -> Int { Int(Int16(truncatingIfNeeded: u16(i))) }
    private func u32(_ i: Int) -> Int { u16(i) << 16 | u16(i + 2) }
    private func part(_ i: Int) -> Double { Double(i16(i)) / 16_384 }

    /// `values`: of the axes that aren't at their usual place. An optical size that nobody gives is the size of the font.
    init(_ file: FontFile, _ values: [UInt32: Double], size: Double, key: [Double]) {
        (self.file, b, self.key) = (file, file.bytes, key)
        let b = file.bytes
        func u16(_ i: Int) -> Int { i + 1 < b.count ? Int(b[i]) << 8 | Int(b[i + 1]) : 0 }
        func part(_ i: Int) -> Double { Double(Int16(truncatingIfNeeded: u16(i))) / 16_384 }
        var map = file.tables["avar"].map { $0 + 8 }
        at = file.axes.map { a in
            let v = min(max(values[a.tag] ?? (a.tag == 0x6F70_737A ? size : a.usual), a.min), a.max)
            var n = v == a.usual ? 0 : v < a.usual ? (v - a.usual) / (a.usual - a.min) : (v - a.usual) / (a.max - a.usual)
            guard let m = map else { return n }
            let count = u16(m)
            map = m + 2 + 4 * count
            for k in 0..<max(0, count - 1) {
                let (p, q, r, s) = (part(m + 2 + 4 * k), part(m + 4 + 4 * k), part(m + 6 + 4 * k), part(m + 8 + 4 * k))
                if p <= n, n <= r { n = r > p ? q + (s - q) * (n - p) / (r - p) : q; break }
            }
            return n
        }
        if let h = file.tables["HVAR"], at.contains(where: { $0 != 0 }) { wide = store(h + u32(h + 4)) }
        if let g = file.tables["GDEF"], u16(g + 2) >= 3, u32(g + 14) != 0, at.contains(where: { $0 != 0 }) { near = store(g + u32(g + 14)) }
        if let g = file.tables["GPOS"] { kerns = kernings(g) }
    }

    // MARK: What a place of the axes adds

    /// The deltas of a table, and how much of each of its regions counts here.
    private struct Store { let at: Int, much: [Double] }
    private func store(_ s: Int) -> Store {
        let r = s + u32(s + 2), axes = u16(r)
        return Store(at: s, much: (0..<u16(r + 2)).map { i in
            var k = 1.0
            for a in 0..<min(axes, at.count) {
                let one = r + 4 + 6 * (i * axes + a), (lo, top, hi, x) = (part(one), part(one + 2), part(one + 4), at[a])
                if top == 0 || lo > top || top > hi || lo < 0 && hi > 0 || x == top { continue }
                if x <= lo || x >= hi { return 0 }
                k *= x < top ? (x - lo) / (top - lo) : (hi - x) / (hi - top)
            }
            return k
        })
    }
    private func delta(_ s: Store, _ outer: Int, _ inner: Int) -> Double {
        guard outer < u16(s.at + 6) else { return 0 }
        let d = s.at + u32(s.at + 8 + 4 * outer), long = u16(d + 2) & 0x8000 != 0, words = u16(d + 2) & 0x7FFF, regions = u16(d + 4)
        guard inner < u16(d) else { return 0 }
        let (big, small) = long ? (4, 2) : (2, 1)
        var i = d + 6 + 2 * regions + inner * (words * big + (regions - words) * small), sum = 0.0
        for k in 0..<regions {
            let v: Int
            if k < words { v = long ? Int(Int32(truncatingIfNeeded: u32(i))) : i16(i); i += big } else { v = long ? i16(i) : i < b.count ? Int(Int8(bitPattern: b[i])) : 0; i += small }
            let region = u16(d + 6 + 2 * k)
            if region < s.much.count { sum += Double(v) * s.much[region] }
        }
        return sum
    }
    /// How wide a glyph is, in units of the file.
    func width(_ g: UInt16) -> Double {
        let usual = Double(file.widths.isEmpty ? 0 : file.widths[min(Int(g), file.widths.count - 1)])
        guard let wide, let h = file.tables["HVAR"] else { return usual }
        guard u32(h + 8) != 0 else { return usual + delta(wide, 0, Int(g)) }
        let m = h + u32(h + 8), kind = Int(b[m + 1]), short = b[m] == 0, n = short ? u16(m + 2) : u32(m + 2), size = (kind >> 4 & 3) + 1, bits = (kind & 15) + 1
        guard n > 0 else { return usual }
        var e = 0
        for k in 0..<size { let i = m + (short ? 4 : 6) + min(Int(g), n - 1) * size + k; e = e << 8 | (i < b.count ? Int(b[i]) : 0) }
        return usual + delta(wide, e >> bits, e & (1 << bits - 1))
    }

    // MARK: Two glyphs side by side

    /// The lookups of the `kern` feature, for Latin letters.
    private func kernings(_ g: Int) -> [Int] {
        let scripts = g + u16(g + 4), features = g + u16(g + 6), lookups = g + u16(g + 8)
        let all = (0..<u16(scripts)).map { (tag: u32(scripts + 2 + 6 * $0), at: scripts + u16(scripts + 6 + 6 * $0)) }
        guard let s = (all.first { $0.tag == 0x6C61_746E } ?? all.first { $0.tag == 0x4446_4C54 })?.at, u16(s) != 0 else { return [] }
        let own = s + u16(s)
        var found: Set<Int> = []
        for k in 0..<u16(own + 4) {
            let f = features + 2 + 6 * u16(own + 6 + 2 * k)
            guard u32(f) == 0x6B65_726E else { continue }
            let t = features + u16(f + 4)
            for i in 0..<u16(t + 2) { found.insert(u16(t + 4 + 2 * i)) }
        }
        return found.sorted().map { lookups + u16(lookups + 2 + 2 * $0) }
    }
    private func cover(_ t: Int, _ g: Int) -> Int? {
        var (lo, hi) = (0, u16(t + 2) - 1)
        while lo <= hi {
            let m = (lo + hi) / 2
            if u16(t) == 1 { let v = u16(t + 4 + 2 * m); if v == g { return m }; if v < g { lo = m + 1 } else { hi = m - 1 } }
            else { let r = t + 4 + 6 * m; if g < u16(r) { hi = m - 1 } else if g > u16(r + 2) { lo = m + 1 } else { return u16(r + 4) + g - u16(r) } }
        }
        return nil
    }
    private func kind(_ t: Int, _ g: Int) -> Int {
        if u16(t) == 1 { let i = g - u16(t + 2); return i >= 0 && i < u16(t + 4) ? u16(t + 6 + 2 * i) : 0 }
        var (lo, hi) = (0, u16(t + 2) - 1)
        while lo <= hi { let m = (lo + hi) / 2, r = t + 4 + 6 * m; if g < u16(r) { hi = m - 1 } else if g > u16(r + 2) { lo = m + 1 } else { return u16(r + 4) } }
        return 0
    }
    /// What a value says of how far the pen goes on. `base`: where its table begins.
    private func farther(_ at: Int, _ format: Int, _ base: Int) -> Double {
        var i = at, v = 0.0
        for bit in 0..<8 where format >> bit & 1 != 0 {
            if bit == 2 { v += Double(i16(i)) }
            if bit == 6, u16(i) != 0, let near { let d = base + u16(i); if u16(d + 4) == 0x8000 { v += delta(near, u16(d), u16(d + 2)) } }
            i += 2
        }
        return v
    }
    private func moved(_ lookup: Int, _ g: Int, _ h: Int) -> Double {
        for k in 0..<u16(lookup + 4) {
            var t = lookup + u16(lookup + 6 + 2 * k), type = u16(lookup)
            if type == 9 { type = u16(t + 2); t += u32(t + 4) }
            guard type == 2, let i = cover(t + u16(t + 2), g) else { continue }
            let f = u16(t + 4), one = 2 * f.nonzeroBitCount, both = one + 2 * u16(t + 6).nonzeroBitCount
            if u16(t) == 1 {
                let p = t + u16(t + 10 + 2 * i)
                var (lo, hi) = (0, u16(p) - 1)
                while lo <= hi { let m = (lo + hi) / 2, r = p + 2 + m * (2 + both); if u16(r) == h { return farther(r + 2, f, p) }; if u16(r) < h { lo = m + 1 } else { hi = m - 1 } }
            } else { return farther(t + 16 + (kind(t + u16(t + 8), g) * u16(t + 14) + kind(t + u16(t + 10), h)) * both, f, t) }
        }
        return 0
    }
    /// How much farther the pen goes on after `a` when `c` comes next, in units of the file.
    func kern(_ a: UInt16, _ c: UInt16) -> Double {
        guard !kerns.isEmpty else { return 0 }
        let key = UInt32(a) << 16 | UInt32(c)
        return lock.withLock {
            if let k = pairs[key] { return Double(k) / 256 }
            let v = kerns.reduce(0) { $0 + moved($1, Int(a), Int(c)) }
            pairs[key] = Int((v * 256).rounded())
            return v
        }
    }
}
extension FontFile {
    /// The glyphs that features put in the place of others, one for one: `tnum`, with digits as wide as each other, or a font's own other letters.
    /// One step after the other, in the order that the file has for them, whatever the order they were asked for in.
    func others(_ tags: [String]) -> [[UInt16: UInt16]] {
        lock.withLock {
            let asked = tags.joined(separator: " ")
            if let known = swaps[asked] { return known }
            var steps: [[UInt16: UInt16]] = []
            func u16(_ i: Int) -> Int { i >= 0 && i + 1 < bytes.count ? Int(bytes[i]) << 8 | Int(bytes[i + 1]) : 0 }
            func u32(_ i: Int) -> Int { u16(i) << 16 | u16(i + 2) }
            if let g = tables["GSUB"] {
                let features = g + u16(g + 6), lookups = g + u16(g + 8), want = tags.map { $0.utf8.reduce(0) { $0 << 8 | Int($1) } }
                var found: Set<Int> = []
                for k in 0..<u16(features) where want.contains(u32(features + 2 + 6 * k)) { let t = features + u16(features + 6 + 6 * k); for i in 0..<u16(t + 2) { found.insert(u16(t + 4 + 2 * i)) } }
                for l in found.sorted().map({ lookups + u16(lookups + 2 + 2 * $0) }) {
                    var all: [UInt16: UInt16] = [:]
                    for k in 0..<u16(l + 4) {
                        var t = l + u16(l + 6 + 2 * k), type = u16(l)
                        if type == 7 { type = u16(t + 2); t += u32(t + 4) }
                        guard type == 1 else { continue }
                        let c = t + u16(t + 2)
                        var from: [Int] = []
                        if u16(c) == 1 { from = (0..<u16(c + 2)).map { u16(c + 4 + 2 * $0) } } else { for i in 0..<u16(c + 2) { let r = c + 4 + 6 * i; if u16(r) <= u16(r + 2) { from += Array(u16(r)...u16(r + 2)) } } }
                        for (i, g) in from.enumerated() where all[UInt16(g)] == nil { all[UInt16(g)] = UInt16(truncatingIfNeeded: u16(t) == 1 ? g + u16(t + 4) : u16(t + 6 + 2 * i)) }
                    }
                    if !all.isEmpty { steps.append(all) }
                }
            }
            swaps[asked] = steps
            return steps
        }
    }
    /// The axis that a number or its four letters name.
    func cut(_ variation: [AnyHashable: Any]?, size: CGFloat) -> FontCut {
        var v: [UInt32: Double] = [:]
        for (k, x) in variation ?? [:] { if let tag = (k as? NSNumber)?.uint32Value ?? (k as? Int).map(UInt32.init), let x = (x as? NSNumber)?.doubleValue ?? x as? Double ?? (x as? CGFloat).map(Double.init) ?? (x as? Int).map(Double.init) { v[tag] = x } }
        // An optical size past the ends of the axis is the same one.
        let key = axes.map { a in min(max(v[a.tag] ?? (a.tag == 0x6F70_737A ? Double(size) : a.usual), a.min), a.max) }
        return lock.withLock { if let c = cuts[key] { return c }; let c = FontCut(self, v, size: Double(size), key: key); cuts[key] = c; return c }
    }
}
