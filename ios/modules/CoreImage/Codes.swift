import CoreGraphics

// Writing for machines: squares of QR, and the bars of Code 128.

/// One px for each dark or light field, the first row on top.
private func fields(_ dark: [[Bool]]) -> CIImage {
    let h = dark.count, w = dark.first?.count ?? 0
    return CIImage(Box(0, 0, w, h)) { b, _ in let p = Piece(b); for y in b.y0..<b.y1 { let r = dark[h - 1 - y], t = p.row(y); for x in 0..<p.width { t[x] = r[b.x0 + x] ? Four(0, 0, 0, 1) : Four(repeating: 1) } }; return p }.samplingNearest()
}
private func bordered(_ q: QR) -> CIImage {
    let empty = [Bool](repeating: false, count: q.size + 2)
    return fields([empty] + q.dark.map { [false] + $0 + [false] } + [empty])
}

let codes: [String: Maker] = [
    "QRCodeGenerator": { g in
        guard let d = g.f["inputMessage"] as? Data, let level = "LMQH".firstIndex(of: (g.f["inputCorrectionLevel"] as? String)?.first ?? "M"), let q = QR([UInt8](d), level: "LMQH".distance(from: "LMQH".startIndex, to: level)) else { return nil }
        return bordered(q)
    },
    "BarcodeGenerator": { g in
        guard let d = g.f["inputBarcodeDescriptor"] else { return nil }
        guard let d = d as? CIQRCodeDescriptor else { unready("a code from a \(type(of: d))") }
        guard let level = [CIQRCodeDescriptor.ErrorCorrectionLevel.levelL, .levelM, .levelQ, .levelH].firstIndex(of: d.errorCorrectionLevel), let q = QR(holding: [UInt8](d.errorCorrectedPayload), d.symbolVersion, level: level, mask: Int(d.maskPattern)) else { return nil }
        return bordered(q)
    },
    "Code128BarcodeGenerator": { g in
        guard let d = g.f["inputMessage"] as? Data, let bars = bars128([UInt8](d)) else { return nil }
        let quiet = Int(g.number("QuietSpace")), high = Int(g.number("BarcodeHeight")), side = [Bool](repeating: false, count: quiet), empty = [Bool](repeating: false, count: bars.count + 2 * quiet)
        return fields([[Bool]](repeating: empty, count: quiet) + [[Bool]](repeating: side + bars + side, count: high) + [[Bool]](repeating: empty, count: quiet))
    },
]

/// The fields of a code of QR: the smallest that holds the message, with the pattern over it that reads best.
struct QR {
    let size: Int
    private(set) var dark: [[Bool]]
    private var fixed: [[Bool]]
    private static let more: [[Int]] = [
        [7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30, 30, 26, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
        [10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28],
        [13, 22, 18, 26, 18, 24, 18, 22, 20, 24, 28, 26, 24, 20, 30, 24, 28, 28, 26, 30, 28, 30, 30, 30, 30, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
        [17, 28, 22, 16, 22, 28, 26, 26, 24, 28, 24, 28, 22, 24, 24, 30, 28, 28, 26, 28, 30, 24, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
    ]
    private static let blocks: [[Int]] = [
        [1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8, 8, 9, 9, 10, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 19, 20, 21, 22, 24, 25],
        [1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49],
        [1, 1, 2, 2, 4, 4, 6, 6, 8, 8, 8, 10, 12, 16, 12, 17, 16, 18, 21, 20, 23, 23, 25, 27, 29, 34, 34, 35, 38, 40, 43, 45, 48, 51, 53, 56, 59, 62, 65, 68],
        [1, 1, 2, 4, 4, 4, 5, 6, 8, 8, 11, 11, 16, 16, 18, 16, 19, 21, 25, 25, 25, 34, 30, 32, 35, 37, 40, 42, 45, 48, 51, 54, 57, 60, 63, 66, 70, 74, 77, 81],
    ]
    private static let letters = [UInt8]("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:".utf8)
    /// All bytes that a version has room for.
    private static func room(_ v: Int) -> Int { var n = (16 * v + 128) * v + 64; if v > 1 { let a = v / 7 + 2; n -= (25 * a - 10) * a - 55; if v > 6 { n -= 36 } }; return n / 8 }

    init?(_ message: [UInt8], level: Int) {
        var v = 1, bits: [Bool] = []
        while true {
            if v == 1 || v == 10 || v == 27 { bits = QR.packed(message, v) }
            if bits.count <= (QR.room(v) - QR.more[level][v - 1] * QR.blocks[level][v - 1]) * 8 { break }
            v += 1
            if v > 40 { return nil }
        }
        let holds = (QR.room(v) - QR.more[level][v - 1] * QR.blocks[level][v - 1]) * 8
        bits += [Bool](repeating: false, count: min(4, holds - bits.count))
        bits += [Bool](repeating: false, count: (8 - bits.count % 8) % 8)
        var bytes = stride(from: 0, to: bits.count, by: 8).map { i in (0..<8).reduce(UInt8(0)) { $0 << 1 | (bits[i + $1] ? 1 : 0) } }, pad: UInt8 = 0xEC
        while bytes.count < holds / 8 { bytes.append(pad); pad ^= 0xEC ^ 0x11 }
        size = 17 + 4 * v
        dark = [[Bool]](repeating: [Bool](repeating: false, count: size), count: size)
        fixed = dark
        frame(v)
        fill(QR.mixed(bytes, v, level))
        // The pattern after which least looks like something else.
        var best = 0, least = Int.max
        for m in 0..<8 { var t = self; t.turn(m); t.say(m, level); let n = t.cost; if n < least { (best, least) = (m, n) } }
        turn(best)
        say(best, level)
    }
    /// What somebody read in one: all its bytes as they are, and which pattern lay over it.
    init?(holding bytes: [UInt8], _ v: Int, level: Int, mask: Int) {
        guard bytes.count == QR.room(v) - QR.more[level][v - 1] * QR.blocks[level][v - 1] else { return nil }
        size = 17 + 4 * v
        dark = [[Bool]](repeating: [Bool](repeating: false, count: size), count: size)
        fixed = dark
        frame(v)
        fill(QR.mixed(bytes, v, level))
        turn(mask)
        say(mask, level)
    }
    /// The message in the fewest bits: numbers, capitals and bytes are written in ways of their own.
    private static func packed(_ m: [UInt8], _ v: Int) -> [Bool] {
        let wide = v < 10 ? [10, 9, 8] : v < 27 ? [12, 11, 16] : [14, 13, 16]
        func may(_ c: UInt8, _ k: Int) -> Int? { k == 0 ? ((48...57).contains(c) ? 20 : nil) : k == 1 ? (letters.contains(c) ? 33 : nil) : 48 }
        // In sixths of bits, from the end: what it costs from here on in each way.
        let none = Int.max / 4
        var cost = [Int](repeating: 0, count: 3), next: [[Int]] = []
        for c in m.reversed() {
            var now = [Int](repeating: none, count: 3), to = [0, 1, 2]
            for k in 0..<3 { if let n = may(c, k) {
                (now[k], to[k]) = (n + cost[k], k)
                for j in 0..<3 where j != k && !next.isEmpty && cost[j] < none { let t = n + (4 + wide[j]) * 6 + (cost[j] + 5) / 6 * 6; if t < now[k] { (now[k], to[k]) = (t, j) } }
            } }
            cost = now
            next.append(to)
        }
        next.reverse()
        var out: [Bool] = []
        func put(_ n: Int, _ count: Int) { for i in stride(from: count - 1, through: 0, by: -1) { out.append(n >> i & 1 == 1) } }
        if m.isEmpty { put(4, 4); put(0, wide[2]); return out }
        var k = (0..<3).min { cost[$0] + (4 + wide[$0]) * 6 < cost[$1] + (4 + wide[$1]) * 6 }!, i = 0
        while i < m.count {
            var j = i, after = k
            repeat { after = next[j][k]; j += 1 } while j < m.count && after == k
            put(1 << k, 4)
            put(j - i, wide[k])
            let part = Array(m[i..<j])
            switch k {
            case 0: for s in stride(from: 0, to: part.count, by: 3) { let d = part[s..<min(part.count, s + 3)]; put(d.reduce(0) { $0 * 10 + Int($1) - 48 }, [0, 4, 7, 10][d.count]) }
            case 1: for s in stride(from: 0, to: part.count, by: 2) { let d = part[s..<min(part.count, s + 2)].map { letters.firstIndex(of: $0)! }; d.count == 2 ? put(d[0] * 45 + d[1], 11) : put(d[0], 6) }
            default: for b in part { put(Int(b), 8) }
            }
            (i, k) = (j, after)
        }
        return out
    }
    private static func times(_ a: UInt8, _ b: UInt8) -> UInt8 { var r = 0; for i in stride(from: 7, through: 0, by: -1) { r = r << 1 ^ (r >> 7) * 0x11D; r ^= Int(b >> i & 1) * Int(a) }; return UInt8(truncatingIfNeeded: r) }
    /// In blocks, each with bytes to mend it by, a byte of each in turn.
    private static func mixed(_ d: [UInt8], _ v: Int, _ level: Int) -> [UInt8] {
        let n = blocks[level][v - 1], m = more[level][v - 1], all = room(v), few = n - all % n, short = all / n
        var by = [UInt8](repeating: 0, count: m), root: UInt8 = 1
        by[m - 1] = 1
        for _ in 0..<m { for j in 0..<m { by[j] = times(by[j], root); if j + 1 < m { by[j] ^= by[j + 1] } }; root = times(root, 2) }
        var parts: [[UInt8]] = [], mends: [[UInt8]] = [], at = 0
        for i in 0..<n {
            let p = Array(d[at..<at + short - m + (i < few ? 0 : 1)])
            at += p.count
            var r = [UInt8](repeating: 0, count: m)
            for b in p { let f = b ^ r.removeFirst(); r.append(0); for j in 0..<m { r[j] ^= times(by[j], f) } }
            parts.append(p)
            mends.append(r)
        }
        var out: [UInt8] = []
        for i in 0...short - m { for p in parts where i < p.count { out.append(p[i]) } }
        for i in 0..<m { for r in mends { out.append(r[i]) } }
        return out
    }
    private mutating func set(_ x: Int, _ y: Int, _ on: Bool) { if x >= 0, y >= 0, x < size, y < size { dark[y][x] = on; fixed[y][x] = true } }
    private mutating func frame(_ v: Int) {
        for i in 0..<size { set(6, i, i % 2 == 0); set(i, 6, i % 2 == 0) }
        for (cx, cy) in [(3, 3), (size - 4, 3), (3, size - 4)] { for y in -4...4 { for x in -4...4 { let d = max(abs(x), abs(y)); set(cx + x, cy + y, d != 2 && d != 4) } } }
        if v > 1 {
            let n = v / 7 + 2, step = (v * 8 + n * 3 + 5) / (n * 4 - 4) * 2, at = [6] + (0..<n - 1).map { v * 4 + 10 - $0 * step }.reversed()
            for (i, cx) in at.enumerated() { for (j, cy) in at.enumerated() where !(i == 0 && j == 0 || i == 0 && j == n - 1 || i == n - 1 && j == 0) { for y in -2...2 { for x in -2...2 { set(cx + x, cy + y, max(abs(x), abs(y)) != 1) } } } }
        }
        if v > 6 {
            var r = v
            for _ in 0..<12 { r = r << 1 ^ (r >> 11) * 0x1F25 }
            let b = v << 12 | r
            for i in 0..<18 { let on = b >> i & 1 == 1; set(size - 11 + i % 3, i / 3, on); set(i / 3, size - 11 + i % 3, on) }
        }
        say(0, 0)
    }
    /// How much is mended and which pattern lies over it, twice.
    private mutating func say(_ mask: Int, _ level: Int) {
        let d = [1, 0, 3, 2][level] << 3 | mask
        var r = d
        for _ in 0..<10 { r = r << 1 ^ (r >> 9) * 0x537 }
        let b = (d << 10 | r) ^ 0x5412
        func on(_ i: Int) -> Bool { b >> i & 1 == 1 }
        for i in 0..<6 { set(8, i, on(i)) }
        set(8, 7, on(6)); set(8, 8, on(7)); set(7, 8, on(8))
        for i in 9..<15 { set(14 - i, 8, on(i)) }
        for i in 0..<8 { set(size - 1 - i, 8, on(i)) }
        for i in 8..<15 { set(8, size - 15 + i, on(i)) }
        set(8, size - 8, true)
    }
    private mutating func fill(_ b: [UInt8]) {
        var i = 0, right = size - 1
        while right >= 1 {
            if right == 6 { right = 5 }
            for n in 0..<size { for j in 0..<2 {
                let x = right - j, y = (right + 1) & 2 == 0 ? size - 1 - n : n
                if !fixed[y][x], i < b.count * 8 { dark[y][x] = b[i >> 3] >> (7 - i & 7) & 1 == 1; i += 1 }
            } }
            right -= 2
        }
    }
    private mutating func turn(_ m: Int) {
        for y in 0..<size { for x in 0..<size where !fixed[y][x] {
            let on = switch m { case 0: (x + y) % 2 == 0; case 1: y % 2 == 0; case 2: x % 3 == 0; case 3: (x + y) % 3 == 0; case 4: (x / 3 + y / 2) % 2 == 0; case 5: x * y % 2 + x * y % 3 == 0; case 6: (x * y % 2 + x * y % 3) % 2 == 0; default: ((x + y) % 2 + x * y % 3) % 2 == 0 }
            if on { dark[y][x].toggle() }
        } }
    }
    private var cost: Int {
        var n = 0, count = 0
        let eye: [[Bool]] = [[true, false, true, true, true, false, true, false, false, false, false], [false, false, false, false, true, false, true, true, true, false, true]]
        for way in 0..<2 { for a in 0..<size {
            let line = (0..<size).map { way == 0 ? dark[a][$0] : dark[$0][a] }
            var run = 1
            for i in 1...size { if i < size, line[i] == line[i - 1] { run += 1 } else { if run >= 5 { n += run - 2 }; run = 1 } }
            for i in 0...size - 11 { for e in eye where line[i] == e[0] && line[i..<i + 11].elementsEqual(e) { n += 40 } }
        } }
        for y in 0..<size { for x in 0..<size { if dark[y][x] { count += 1 }; if x > 0, y > 0, dark[y][x] == dark[y - 1][x], dark[y][x] == dark[y][x - 1], dark[y][x] == dark[y - 1][x - 1] { n += 3 } } }
        return n + abs(count * 20 - size * size * 10) / (size * size) * 10
    }
}

/// The bars of a text in the fewest signs: pairs of numbers are one.
private func bars128(_ m: [UInt8]) -> [Bool]? {
    guard !m.isEmpty, m.allSatisfy({ $0 < 128 }) else { return nil }
    // Six widths each, bar and space in turn.
    let signs = "212222222122222221121223121322131222122213122312132212221213221312231212112232122132122231113222123122123221223211221132221231213212223112312131311222321122321221312212322112322211212123212321232121111323131123131321112313132113132311211313231113231311112133112331132131113123113321133121313121211331231131213113213311213131311123311321331121312113312311332111314111221411431111111224111422121124121421141122141221112214112412122114122411142112142211241211221114413111241112134111111242121142121241114212124112124211411212421112421211212141214121412121111143111341131141114113114311411113411311113141114131311141411131211412211214211232"
    let wide = Array(signs.utf8).map { Int($0) - 48 }
    func numbers(_ i: Int) -> Int { var n = 0; while i + n < m.count, (48...57).contains(m[i + n]) { n += 1 }; return n }
    var out: [Int] = [], set = 0, i = 0
    func go(_ to: Int) { if out.isEmpty { out.append(102 + to) } else if set != to { out.append(102 - to) }; set = to }
    while i < m.count {
        let n = numbers(i)
        if n >= 4 || n >= 2 && (set == 3 || n == m.count) {
            // An odd one goes before the pairs, unless they come first of all.
            if n % 2 == 1, set != 3, !out.isEmpty { go(2); out.append(Int(m[i]) - 32); i += 1; continue }
            go(3)
            out.append(Int(m[i] - 48) * 10 + Int(m[i + 1] - 48))
            i += 2
        } else if m[i] < 32 { go(1); out.append(Int(m[i]) + 64); i += 1 } else if set == 1, m[i] < 96 { out.append(Int(m[i]) - 32); i += 1 } else { go(2); out.append(Int(m[i]) - 32); i += 1 }
    }
    out.append(zip(out, [1] + Array(1...max(1, out.count))).reduce(0) { $0 + $1.0 * $1.1 } % 103)
    var bars: [Bool] = []
    for s in out { for k in 0..<6 { bars += [Bool](repeating: k % 2 == 0, count: wide[s * 6 + k]) } }
    for (k, w) in [2, 3, 3, 1, 1, 1, 2].enumerated() { bars += [Bool](repeating: k % 2 == 0, count: w) }
    return bars
}
