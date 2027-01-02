import Foundation

// Fonts of PostScript: Type 1, and its compact form (CFF). Files of PDF have them bare, without what makes a font of OpenType of them;
// the painter knows that alone. So the first kind is read and written anew as the second, and that is wrapped up. Files of PDF that are
// written here have their letters in the compact form too.

@_spi(Modules) public final class OldFont {
    private(set) var names: [String] = [], codes: [Int: String] = [:], count = 0, units = 1000
    /// For a font whose glyphs have numbers and no names: those.
    private(set) var isNumbered = false, numbers: [Int] = []
    /// Codes that lead to a glyph right away.
    private(set) var direct: [Int: Int] = [:]
    /// The glyphs of a Type 1, y up.
    private(set) var shapes: [CGPath] = []

    // MARK: The compact form

    init?(compact b: [UInt8]) {
        guard b.count > 8, b[0] == 1 else { return nil }
        func index(_ at: Int) -> (parts: [Range<Int>], end: Int)? {
            guard at + 2 <= b.count else { return nil }
            let n = Int(b[at]) << 8 | Int(b[at + 1])
            guard n > 0 else { return ([], at + 2) }
            guard at + 3 <= b.count else { return nil }
            let size = Int(b[at + 2]), first = at + 3 + (n + 1) * size - 1
            guard size >= 1, size <= 4, first <= b.count else { return nil }
            func off(_ i: Int) -> Int { (0..<size).reduce(0) { $0 << 8 | Int(b[at + 3 + i * size + $1]) } }
            var parts: [Range<Int>] = [], from = off(0)
            for i in 1...n { let to = off(i); guard to >= from, first + to <= b.count else { return nil }; parts.append((first + from)..<(first + to)); from = to }
            return (parts, first + from)
        }
        func dict(_ r: Range<Int>) -> [Int: [Double]] {
            var out: [Int: [Double]] = [:], held: [Double] = [], i = r.lowerBound
            while i < r.upperBound {
                let c = Int(b[i])
                i += 1
                switch c {
                case 0...21: if c == 12, i < r.upperBound { out[1200 + Int(b[i])] = held; i += 1 } else { out[c] = held }; held = []
                case 28 where i + 1 < r.upperBound: held.append(Double(Int16(truncatingIfNeeded: Int(b[i]) << 8 | Int(b[i + 1])))); i += 2
                case 29 where i + 3 < r.upperBound: held.append(Double(Int32(truncatingIfNeeded: (0..<4).reduce(0) { $0 << 8 | Int(b[i + $1]) }))); i += 4
                case 30:
                    var s = "", over = false
                    while !over, i < r.upperBound { for n in [b[i] >> 4, b[i] & 15] where !over { switch n { case 0...9: s += String(n); case 10: s += "."; case 11: s += "E"; case 12: s += "E-"; case 14: s += "-"; default: over = true } }; i += 1 }
                    held.append(Double(s) ?? 0)
                case 32...246: held.append(Double(c - 139))
                case 247...250 where i < r.upperBound: held.append(Double((c - 247) * 256 + Int(b[i]) + 108)); i += 1
                case 251...254 where i < r.upperBound: held.append(Double(-(c - 251) * 256 - Int(b[i]) - 108)); i += 1
                default: break
                }
            }
            return out
        }
        guard let n = index(Int(b[2])), let t = index(n.end), let first = t.parts.first, let s = index(t.end) else { return nil }
        let top = dict(first)
        guard let at = top[17]?.first, let all = index(Int(at)) else { return nil }
        count = all.parts.count
        isNumbered = top[1230] != nil
        if let m = top[1207], let a = m.first, a > 0 { units = max(16, min(16384, Int((1 / a).rounded()))) }
        func string(_ i: Int) -> String { i < 391 ? PDFNames.strings[i] : i - 391 < s.parts.count ? String(decoding: b[s.parts[i - 391]], as: UTF8.self) : "" }
        func u16(_ i: Int) -> Int { i + 1 < b.count ? Int(b[i]) << 8 | Int(b[i + 1]) : 0 }
        // Which glyph is what.
        var ids = [0], i = Int(top[15]?.first ?? 0)
        if i <= 2 { ids = Array(0..<max(1, count)) }
        else {
            let form = b[min(i, b.count - 1)]
            i += 1
            while ids.count < count, i < b.count {
                let a = u16(i)
                i += 2
                switch form { case 0: ids.append(a); case 1: let n = i < b.count ? Int(b[i]) : 0; i += 1; ids += a...(a + n); default: let n = u16(i); i += 2; ids += a...(a + n) }
            }
        }
        ids.removeLast(max(0, ids.count - count))
        if isNumbered { numbers = ids; return }
        names = ids.map(string)
        let e = Int(top[16]?.first ?? 0)
        if e == 0 { for (c, u) in PDFNames.standard.enumerated() { if u != 0, let n = PDFNames.names[u] { codes[c + 32] = n } } }
        else if e > 1, e + 1 < b.count {
            var at = e + 2, g = 1
            if b[e] & 127 == 0 { for k in 0..<Int(b[e + 1]) where at + k < b.count { direct[Int(b[at + k])] = k + 1 }; at += Int(b[e + 1]) }
            else { for _ in 0..<Int(b[e + 1]) where at + 1 < b.count { for c in Int(b[at])...(Int(b[at]) + Int(b[at + 1])) { direct[c] = g; g += 1 }; at += 2 } }
            if b[e] & 128 != 0, at < b.count { for k in 0..<Int(b[at]) where at + 3 + 3 * k < b.count { codes[Int(b[at + 1 + 3 * k])] = string(u16(at + 2 + 3 * k)) } }
            for (c, g) in direct where g < names.count && codes[c] == nil { codes[c] = names[g] }
        }
    }

    // MARK: The first kind

    private static func opened(_ b: ArraySlice<UInt8>, _ key: UInt16, _ skip: Int) -> [UInt8] {
        var r = key, out: [UInt8] = []
        out.reserveCapacity(b.count)
        for c in b { out.append(c ^ UInt8(r >> 8)); r = (UInt16(c) &+ r) &* 52845 &+ 22719 }
        return Array(out.dropFirst(skip))
    }
    init?(typeOne all: [UInt8]) {
        var b = all
        // In pieces that say how long they are, as files on a disk have them.
        if b.first == 128 { var out: [UInt8] = [], i = 0; while i + 6 <= b.count, b[i] == 128, b[i + 1] != 3 { let n = Int(b[i + 2]) | Int(b[i + 3]) << 8 | Int(b[i + 4]) << 16 | Int(b[i + 5]) << 24; out += b[(i + 6)..<min(b.count, i + 6 + n)]; i += 6 + n }; b = out }
        func find(_ w: String, in b: [UInt8], from: Int = 0) -> Int? { let w = Array(w.utf8); guard b.count >= w.count, from <= b.count - w.count else { return nil }; return (from...(b.count - w.count)).first { i in b[i] == w[0] && w.indices.allSatisfy { b[i + $0] == w[$0] } } }
        guard let e = find("eexec", in: b) else { return nil }
        var at = e + 5
        while at < b.count, [32, 9, 10, 13].contains(b[at]) { at += 1 }
        var rest = b[at...]
        if rest.prefix(4).allSatisfy({ PDFReader.hex($0) != nil }) { var out: [UInt8] = [], high: UInt8?; for c in rest { if let h = PDFReader.hex(c) { if let k = high { out.append(k << 4 | h); high = nil } else { high = h } } }; rest = out[...] }
        let inner = Self.opened(rest, 55665, 4)
        func number(_ b: [UInt8], _ at: Int) -> (Int, Int)? { var i = at; while i < b.count, b[i] == 32 || b[i] == 10 || b[i] == 13 { i += 1 }; var n = 0, had = false, less = false; if i < b.count, b[i] == 45 { less = true; i += 1 }; while i < b.count, b[i] >= 48, b[i] <= 57, n < 1 << 40 { n = n * 10 + Int(b[i]) - 48; i += 1; had = true }; return had ? (less ? -n : n, i) : nil }
        let skip = find("/lenIV", in: inner).flatMap { number(inner, $0 + 6)?.0 } ?? 4
        if let m = find("/FontMatrix", in: b), m < e, let o = b[m..<e].firstIndex(of: 91) { var r = PDFReader(PDFBytes(Data(b[o..<e])), file: nil); if let a = r.thing()?.list?.items.first?.number, a > 0 { units = max(16, min(16384, Int((1 / a).rounded()))) } }
        // Each is a number of bytes, a word and those bytes.
        func piece(_ at: Int) -> (ArraySlice<UInt8>, Int)? {
            guard let (n, i) = number(inner, at), n >= 0 else { return nil }
            var k = i
            while k < inner.count, inner[k] == 32 { k += 1 }
            while k < inner.count, inner[k] != 32 { k += 1 }
            k += 1
            return k + n <= inner.count ? (inner[k..<(k + n)], k + n) : nil
        }
        func plain(_ s: ArraySlice<UInt8>) -> [UInt8] { skip < 0 ? Array(s) : Self.opened(s, 4330, skip) }
        guard let chars = find("/CharStrings", in: inner) else { return nil }
        var subs: [Int: [UInt8]] = [:]
        if var i = find("/Subrs", in: inner) {
            while let d = find("dup", in: inner, from: i), d < chars || subs.isEmpty { guard let (n, j) = number(inner, d + 3), let (s, k) = piece(j) else { i = d + 3; continue }; if subs[n] != nil { break }; subs[n] = plain(s); i = k; if k > chars, d > chars { break } }
        }
        var says: [(String, [UInt8])] = [], i = chars + 12
        while i < inner.count {
            guard let s = inner[i...].firstIndex(of: 47) else { break }
            // The last one is followed by the end of the list, and nothing of that kind comes after.
            if !says.isEmpty, let end = find("end", in: Array(inner[i..<s])), end >= 0 { break }
            var k = s + 1
            while k < inner.count, inner[k] != 32 { k += 1 }
            guard let (p, next) = piece(k) else { i = k; continue }
            says.append((String(decoding: inner[(s + 1)..<k], as: UTF8.self), plain(p)))
            i = next
        }
        guard !says.isEmpty else { return nil }
        if let z = says.firstIndex(where: { $0.0 == ".notdef" }) { says.swapAt(0, z) } else { says.insert((".notdef", [139, 139, 13, 14]), at: 0) }
        names = says.map(\.0)
        count = says.count
        let by = Dictionary(says.map { ($0.0, $0.1) }) { a, _ in a }
        shapes = says.map { Drawer(subs, by).path($0.1) }
        // The codes: those that all have, or a list of `dup 65 /A put`.
        if let c = find("/Encoding", in: b), c < e {
            var r = PDFReader(PDFBytes(Data(b[(c + 9)..<e])), file: nil), held: [PDFThing] = []
            read: while true {
                switch r.next() {
                case .end: break read
                case .thing(let t): held.append(t)
                case .word(let w):
                    if w == "StandardEncoding" { for (c, u) in PDFNames.standard.enumerated() { if u != 0, let n = PDFNames.names[u] { codes[c + 32] = n } }; break read }
                    if w == "def" || w == "readonly" { break read }
                    if w == "put", held.count > 1, let n = held.last?.name, let c = held[held.count - 2].whole { codes[c] = n }
                    held = []
                }
            }
        }
    }
    /// Follows what a glyph says with a stack of numbers.
    private final class Drawer {
        let subs: [Int: [UInt8]], all: [String: [UInt8]], out = CGMutablePath()
        var s: [Double] = [], post: [Double] = [], x = 0.0, y = 0.0, left = 0.0, bends: [CGPoint]?, over = false, open = false
        init(_ a: [Int: [UInt8]], _ b: [String: [UInt8]]) { (subs, all) = (a, b) }
        func path(_ b: [UInt8]) -> CGPath { run(b, 0); if open { out.closeSubpath() }; return out }
        private func move(_ dx: Double, _ dy: Double) { x += dx; y += dy; if bends != nil { bends!.append(CGPoint(x: x, y: y)) } else { if open { out.closeSubpath() }; out.move(to: CGPoint(x: x, y: y)); open = true } }
        private func line(_ dx: Double, _ dy: Double) { x += dx; y += dy; out.addLine(to: CGPoint(x: x, y: y)) }
        private func curve(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ e: Double, _ f: Double) { let p = CGPoint(x: x + a, y: y + b), q = CGPoint(x: p.x + c, y: p.y + d); (x, y) = (q.x + e, q.y + f); out.addCurve(to: CGPoint(x: x, y: y), control1: p, control2: q) }
        private func run(_ b: [UInt8], _ deep: Int) {
            guard deep < 12 else { return }
            var i = 0
            func at(_ k: Int) -> Double { k < s.count ? s[k] : 0 }
            while i < b.count, !over {
                let c = Int(b[i])
                i += 1
                switch c {
                case 32...246: s.append(Double(c - 139)); continue
                case 247...250: s.append(Double((c - 247) * 256 + (i < b.count ? Int(b[i]) : 0) + 108)); i += 1; continue
                case 251...254: s.append(Double(-(c - 251) * 256 - (i < b.count ? Int(b[i]) : 0) - 108)); i += 1; continue
                case 255: guard i + 3 < b.count else { return }; s.append(Double(Int32(truncatingIfNeeded: (0..<4).reduce(0) { $0 << 8 | Int(b[i + $1]) }))); i += 4; continue
                case 10: if let n = s.popLast(), let sub = subs[Int(n)] { run(sub, deep + 1) }; continue
                case 11: return
                case 13: left = at(0); x = left; y = 0
                case 14: over = true
                case 9: if open { out.closeSubpath(); out.move(to: CGPoint(x: x, y: y)); open = false }
                case 21: move(at(0), at(1))
                case 22: move(at(0), 0)
                case 4: move(0, at(0))
                case 5: line(at(0), at(1))
                case 6: line(at(0), 0)
                case 7: line(0, at(0))
                case 8: curve(at(0), at(1), at(2), at(3), at(4), at(5))
                case 30: curve(0, at(0), at(1), at(2), at(3), 0)
                case 31: curve(at(0), 0, at(1), at(2), 0, at(3))
                case 12:
                    guard i < b.count else { return }
                    let e = b[i]
                    i += 1
                    switch e {
                    case 12: let d = s.popLast() ?? 1, n = s.popLast() ?? 0; s.append(d == 0 ? 0 : n / d); continue
                    case 16:
                        let which = Int(s.popLast() ?? 0), n = Int(s.popLast() ?? 0), given = (0..<max(0, min(n, s.count))).map { _ in s.removeLast() }
                        switch which {
                        case 1: bends = []
                        case 2: break
                        case 0:
                            if let p = bends, p.count >= 7 { out.addCurve(to: p[3], control1: p[1], control2: p[2]); out.addCurve(to: p[6], control1: p[4], control2: p[5]); (x, y) = (p[6].x, p[6].y) }
                            bends = nil
                            post = [y, x]
                        case 3: post = [3]
                        default: post = given
                        }
                        continue
                    case 17: s.append(post.popLast() ?? 0); continue
                    case 33: x = at(0); y = at(1)
                    case 7: left = at(0); (x, y) = (at(0), at(1))
                    case 6:
                        // A letter with an accent, each of which is a glyph.
                        let (asb, ax, ay, base, accent) = (at(0), at(1), at(2), Int(at(3)), Int(at(4))), from = left
                        func named(_ c: Int) -> [UInt8]? { c >= 32 && c < 256 ? PDFNames.names[PDFNames.standard[c - 32]].flatMap { all[$0] } : nil }
                        s = []
                        if let b = named(base) { out.addPath(Drawer(subs, all).path(b)) }
                        if let a = named(accent) { out.addPath(Drawer(subs, all).path(a), transform: CGAffineTransform(translationX: from + ax - asb, y: ay)) }
                        over = true
                    default: break
                    }
                default: break
                }
                s = []
            }
        }
    }

    // MARK: Writing

    private static func index(_ all: [[UInt8]]) -> [UInt8] {
        guard !all.isEmpty else { return [0, 0] }
        let total = all.reduce(1) { $0 + $1.count }, size = total < 256 ? 1 : total < 65_536 ? 2 : total < 1 << 24 ? 3 : 4
        var out: [UInt8] = [UInt8(all.count >> 8), UInt8(all.count & 255), UInt8(size)], at = 1
        func off() { for k in (0..<size).reversed() { out.append(UInt8(truncatingIfNeeded: at >> (8 * k))) } }
        off()
        for a in all { at += a.count; off() }
        for a in all { out += a }
        return out
    }
    private static func whole(_ n: Int) -> [UInt8] {
        switch n {
        case -107...107: [UInt8(n + 139)]
        case 108...1131: [UInt8(247 + (n - 108) >> 8), UInt8((n - 108) & 255)]
        case -1131...(-108): [UInt8(251 + (-n - 108) >> 8), UInt8((-n - 108) & 255)]
        default: [28, UInt8(truncatingIfNeeded: n >> 8), UInt8(truncatingIfNeeded: n)]
        }
    }
    /// A compact font with these shapes, y up, in units of which so many make the size. The glyphs are numbered as they come.
    static func compact(_ all: [CGPath], _ units: Int, name: String = "F") -> [UInt8] {
        /// Places in 16ths: what comes of them is so close that no px can tell, and no error adds up.
        func put(_ v: Int, _ out: inout [UInt8]) { if v & 15 == 0, abs(v >> 4) < 32_000 { out += whole(v >> 4) } else { let f = v << 12; out += [255, UInt8(truncatingIfNeeded: f >> 24), UInt8(truncatingIfNeeded: f >> 16), UInt8(truncatingIfNeeded: f >> 8), UInt8(truncatingIfNeeded: f)] } }
        func glyph(_ p: CGPath) -> [UInt8] {
            var out: [UInt8] = [], x = 0, y = 0, now = CGPoint.zero, start = CGPoint.zero, drawn = true
            func go(_ q: CGPoint) { let (a, b) = (Int((q.x * 16).rounded()), Int((q.y * 16).rounded())); put(a - x, &out); put(b - y, &out); (x, y) = (a, b) }
            func begin() { if drawn { go(now); out.append(21); drawn = false } }
            for s in p.steps {
                switch s {
                case .move(let q): (now, start, drawn) = (q, q, true)
                case .line(let q): begin(); go(q); out.append(5); now = q
                case .quad(let q, let c): begin(); go(CGPoint(x: now.x + (c.x - now.x) * 2 / 3, y: now.y + (c.y - now.y) * 2 / 3)); go(CGPoint(x: q.x + (c.x - q.x) * 2 / 3, y: q.y + (c.y - q.y) * 2 / 3)); go(q); out.append(8); now = q
                case .curve(let a, let b, let q): begin(); go(a); go(b); go(q); out.append(8); now = q
                case .close: (now, drawn) = (start, true)
                }
            }
            return out + [14]
        }
        let chars = index(all.map(glyph)), called = index([Array(name.utf8)]), none: [UInt8] = [0, 0]
        func five(_ n: Int) -> [UInt8] { [29, UInt8(truncatingIfNeeded: n >> 24), UInt8(truncatingIfNeeded: n >> 16), UInt8(truncatingIfNeeded: n >> 8), UInt8(truncatingIfNeeded: n)] }
        func real(_ d: Double) -> [UInt8] { var n = String(d).replacingOccurrences(of: "e-", with: "c").utf8.map { c -> UInt8 in c == 46 ? 10 : c == 99 ? 12 : c - 48 } + [15]; if n.count & 1 == 1 { n.append(15) }; return [30] + stride(from: 0, to: n.count, by: 2).map { n[$0] << 4 | n[$0 + 1] } }
        let matrix: [UInt8] = units == 1000 ? [] : real(1 / Double(units)) + [139, 139] + real(1 / Double(units)) + [139, 139, 12, 7]
        // The top says where the others are, each number in five bytes so that its own length is known.
        let top = index([matrix + five(0) + [15] + five(0) + [17] + five(0) + five(0) + [18]]).count, from = 4 + called.count + top + 4, set: [UInt8] = all.count > 1 ? [2, 1, 0x87, UInt8((all.count - 2) >> 8), UInt8((all.count - 2) & 255)] : [0]
        return [1, 0, 4, 4] + called + index([matrix + five(from) + [15] + five(from + set.count) + [17] + five(0) + five(from + set.count + chars.count) + [18]]) + none + none + set + chars
    }
    /// What makes a font of OpenType of it: how large it is counted, and how many glyphs there are.
    static func wrapped(_ compact: [UInt8], _ count: Int, _ units: Int) -> [UInt8] {
        func u16(_ n: Int) -> [UInt8] { [UInt8(truncatingIfNeeded: n >> 8), UInt8(truncatingIfNeeded: n)] }
        func u32(_ n: Int) -> [UInt8] { u16(n >> 16) + u16(n) }
        let head = u32(0x10000) + u32(0x10000) + u32(0) + u32(0x5F0F3CF5) + u16(0) + u16(units) + [UInt8](repeating: 0, count: 16) + u16(0) + u16(-units / 4) + u16(units) + u16(units) + u16(0) + u16(8) + u16(2) + u16(0) + u16(0)
        let line = u32(0x10000) + u16(units * 3 / 4) + u16(-units / 4) + [UInt8](repeating: 0, count: 26) + u16(1)
        let tables: [(String, [UInt8])] = [("CFF ", compact), ("head", head), ("hhea", line), ("hmtx", u16(units) + u16(0) + [UInt8](repeating: 0, count: 2 * max(0, count - 1))), ("maxp", u32(0x5000) + u16(count))]
        var out = Array("OTTO".utf8) + u16(tables.count) + u16(64) + u16(2) + u16(16), at = 12 + 16 * tables.count, rest: [UInt8] = []
        for (n, t) in tables { out += Array(n.utf8) + u32(0) + u32(at) + u32(t.count); let gap = (4 - t.count & 3) & 3; rest += t + [UInt8](repeating: 0, count: gap); at += t.count + gap }
        return out + rest
    }

    /// The tables of a font of TrueType or OpenType.
    @_spi(Modules) public struct Tables {
        let b: [UInt8]
        private var all: [String: Range<Int>] = [:]
        public init(_ b: [UInt8]) {
            self.b = b
            var at = 0
            if b.starts(with: Array("ttcf".utf8)) { at = u32(12) }
            for i in 0..<min(64, u16(at + 4)) { let e = at + 12 + 16 * i, from = u32(e + 8); if e + 16 <= b.count, from < b.count { all[String(decoding: b[e..<(e + 4)], as: UTF8.self)] = from..<min(b.count, from + u32(e + 12)) } }
        }
        /// Whether the painter can use it.
        var isWhole: Bool { (self["glyf"] != nil && self["loca"] != nil || self["CFF "] != nil) && (self["maxp"]?.count ?? 0) >= 6 && self["head"].map { $0.count >= 54 && u32($0.lowerBound + 12) == 0x5F0F_3CF5 && u16($0.lowerBound + 18) > 0 } ?? false }
        subscript(_ n: String) -> Range<Int>? { all[n].flatMap { $0.isEmpty ? nil : $0 } }
        private func u16(_ i: Int) -> Int { i >= 0 && i + 1 < b.count ? Int(b[i]) << 8 | Int(b[i + 1]) : 0 }
        private func u32(_ i: Int) -> Int { u16(i) << 16 | u16(i + 2) }
        /// The glyphs of letters, as the tables for Windows, for signs and for the Macintosh have them.
        func letters() -> (windows: [Int: Int], symbol: [Int: Int], mac: [Int: Int]) {
            var out: (windows: [Int: Int], symbol: [Int: Int], mac: [Int: Int]) = ([:], [:], [:])
            guard let t = self["cmap"]?.lowerBound else { return out }
            for i in 0..<min(32, u16(t + 2)) {
                let e = t + 4 + 8 * i, m = part(t + u32(e + 4))
                switch (u16(e), u16(e + 2)) { case (3, 0): out.symbol = m; case (3, 1), (0, _), (3, 10): out.windows.merge(m) { a, _ in a }; case (1, _): out.mac.merge(m) { a, _ in a }; default: break }
            }
            return out
        }
        private func part(_ t: Int) -> [Int: Int] {
            var out: [Int: Int] = [:]
            switch u16(t) {
            case 0: for c in 0..<256 where t + 6 + c < b.count && b[t + 6 + c] != 0 { out[c] = Int(b[t + 6 + c]) }
            case 4:
                let n = u16(t + 6) / 2
                for s in 0..<n {
                    let end = u16(t + 14 + 2 * s), start = u16(t + 16 + 2 * n + 2 * s), by = u16(t + 16 + 4 * n + 2 * s), o = t + 16 + 6 * n + 2 * s, off = u16(o)
                    guard start <= end, start != 0xFFFF else { continue }
                    for c in start...end { let g = off == 0 ? (c + by) & 0xFFFF : { let g = u16(o + off + 2 * (c - start)); return g == 0 ? 0 : (g + by) & 0xFFFF }(); if g != 0 { out[c] = g } }
                }
            case 6: let first = u16(t + 6); for k in 0..<u16(t + 8) { let g = u16(t + 10 + 2 * k); if g != 0 { out[first + k] = g } }
            case 12: for k in 0..<min(20_000, u32(t + 12)) { let e = t + 16 + 12 * k, a = u32(e), z = u32(e + 4), g = u32(e + 8); if z >= a, z - a < 0x20000 { for c in a...z { out[c] = g + c - a } } }
            default: break
            }
            return out
        }
        /// The glyphs by their names.
        public func posts() -> [String: Int] {
            guard let p = self["post"] else { return [:] }
            if u32(p.lowerBound) == 0x10000 { return Dictionary(Self.usual.enumerated().map { ($1, $0) }) { a, _ in a } }
            guard u32(p.lowerBound) == 0x20000 else { return [:] }
            let n = u16(p.lowerBound + 32)
            var out: [String: Int] = [:], names: [String] = [], i = p.lowerBound + 34 + 2 * n
            while i < p.upperBound { let l = Int(b[i]); guard i + 1 + l <= p.upperBound else { break }; names.append(String(decoding: b[(i + 1)..<(i + 1 + l)], as: UTF8.self)); i += 1 + l }
            for g in 0..<n { let k = u16(p.lowerBound + 34 + 2 * g); if k < 258 { out[Self.usual[k]] = g } else if k - 258 < names.count { out[names[k - 258]] = g } }
            return out
        }
        /// The names that need no saying, in their order: those of the Macintosh, and a few more.
        private static let usual: [String] = [".notdef", ".null", "nonmarkingreturn"] + PDFNames.mac.enumerated().compactMap { i, c in i == 95 ? nil : i == 187 ? "currency" : PDFNames.names[c] ?? "apple" }
            + "Lslash lslash Scaron scaron Zcaron zcaron brokenbar Eth eth Yacute yacute Thorn thorn minus multiply onesuperior twosuperior threesuperior onehalf onequarter threequarters franc Gbreve gbreve Idotaccent Scedilla scedilla Cacute cacute Ccaron ccaron dcroat".split(separator: " ").map(String.init)
        /// In thousandths of the size.
        func widths() -> [CGFloat] {
            guard let m = self["hmtx"]?.lowerBound, let h = self["hhea"]?.lowerBound, let u = self["head"].map({ u16($0.lowerBound + 18) }), u > 0, let n = self["maxp"].map({ u16($0.lowerBound + 4) }) else { return [] }
            let many = max(1, u16(h + 34))
            return (0..<n).map { CGFloat(u16(m + 4 * min($0, many - 1))) * 1000 / CGFloat(u) }
        }
    }
}
