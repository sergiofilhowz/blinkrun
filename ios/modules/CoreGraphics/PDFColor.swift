import Foundation

// What a file of PDF says of colours: functions of numbers, the spaces that colours are counted in, and profiles of those.

/// Numbers out of numbers, as the function in a file says.
@_spi(Modules) public final class PDFFunction {
    private enum Word { case number(CGFloat), does(String), block([Word]) }
    private enum Kind { case same, sampled([Int], [CGFloat], [CGFloat], [CGFloat], Int), power([CGFloat], [CGFloat], CGFloat), stitched([PDFFunction], [CGFloat], [CGFloat]), code([Word]), many([PDFFunction]) }
    private let kind: Kind, domain: [CGFloat], range: [CGFloat]
    private init(_ k: Kind, _ d: [CGFloat], _ r: [CGFloat]) { (kind, domain, range) = (k, d, r) }
    public static let same = PDFFunction(.same, [], [])

    public static func read(_ t: PDFThing?, deep: Int = 0) -> PDFFunction? {
        guard deep < 12, let t else { return nil }
        if case .list(let l) = t { let all = l.items.compactMap { read($0, deep: deep + 1) }; return all.count == l.items.count ? PDFFunction(.many(all), [], []) : nil }
        if t.name == "Identity" { return same }
        guard let d = t.dict else { return nil }
        let domain = d.numbers("Domain") ?? [0, 1], range = d.numbers("Range") ?? []
        switch d.whole("FunctionType") {
        case 0?:
            guard case .stream(let s) = t, let b = s.bytes, let size = d.wholes("Size"), size.count * 2 == domain.count, size.allSatisfy({ $0 > 0 }), let bits = d.whole("BitsPerSample"), bits > 0, bits <= 32, range.count > 1 else { return nil }
            let outs = range.count / 2, encode = d.numbers("Encode") ?? size.flatMap { [0, CGFloat($0 - 1)] }, decode = d.numbers("Decode") ?? range, all = size.reduce(1) { $0 * min($1, 1 << 20) } * outs
            guard all <= 1 << 24, encode.count == domain.count, decode.count == range.count else { return nil }
            var r = PDFBits(b), most = CGFloat(1)
            for _ in 0..<bits { most *= 2 }
            return PDFFunction(.sampled(size, (0..<all).map { _ in CGFloat(r.take(bits)) / (most - 1) }, encode, decode, outs), domain, range)
        case 2?: return PDFFunction(.power(d.numbers("C0") ?? [0], d.numbers("C1") ?? [1], d.number("N") ?? 1), domain, range)
        case 3?:
            guard let all = d.list("Functions")?.compactMap({ read($0, deep: deep + 1) }), !all.isEmpty, let cuts = d.numbers("Bounds"), cuts.count == all.count - 1 else { return nil }
            return PDFFunction(.stitched(all, cuts, d.numbers("Encode") ?? all.flatMap { _ in [0, 1] }), domain, range)
        case 4?:
            guard case .stream(let s) = t, let b = s.bytes else { return nil }
            var r = PDFReader(PDFBytes(Data(b)), file: nil)
            guard case .word("{") = r.next() else { return nil }
            return PDFFunction(.code(block(&r, 0)), domain, range)
        default: return nil
        }
    }
    private static func block(_ r: inout PDFReader, _ deep: Int) -> [Word] {
        var out: [Word] = []
        while deep < 64 {
            switch r.next() {
            case .thing(let t): if let n = t.number { out.append(.number(n)) } else if case .yes(let y) = t { out.append(.does(y ? "true" : "false")) }
            case .word("{"): out.append(.block(block(&r, deep + 1)))
            case .word("}"), .end: return out
            case .word(let w): out.append(.does(w))
            }
        }
        return out
    }
    public func of(_ x: [CGFloat]) -> [CGFloat] {
        var x = x
        for i in 0..<min(x.count, domain.count / 2) { x[i] = max(domain[2 * i], min(domain[2 * i + 1], x[i])) }
        var out = made(x)
        for i in 0..<min(out.count, range.count / 2) { out[i] = max(range[2 * i], min(range[2 * i + 1], out[i])) }
        return out
    }
    private func made(_ x: [CGFloat]) -> [CGFloat] {
        switch kind {
        case .same: return x
        case .many(let all): return all.flatMap { $0.of(x) }
        case .power(let a, let b, let n):
            let t = x.first ?? 0, p = n == 1 ? t : pow(t, n)
            return (0..<min(a.count, b.count)).map { a[$0] + p * (b[$0] - a[$0]) }
        case .stitched(let all, let cuts, let encode):
            let t = x.first ?? 0, i = cuts.firstIndex { t < $0 } ?? cuts.count
            let from = i == 0 ? domain[0] : cuts[i - 1], to = i == cuts.count ? domain[1] : cuts[i]
            guard 2 * i + 1 < encode.count else { return all[i].of(x) }
            return all[i].of([to == from ? encode[2 * i] : encode[2 * i] + (t - from) / (to - from) * (encode[2 * i + 1] - encode[2 * i])])
        case .sampled(let size, let all, let encode, let decode, let outs):
            // Between the corners of the cell that it is in.
            var at = [Int](repeating: 0, count: size.count), part = [CGFloat](repeating: 0, count: size.count)
            guard x.count >= size.count else { return [CGFloat](repeating: 0, count: outs) }
            for i in 0..<size.count {
                let (a, b) = (domain[2 * i], domain[2 * i + 1]), e = b == a ? encode[2 * i] : encode[2 * i] + (x[i] - a) / (b - a) * (encode[2 * i + 1] - encode[2 * i]), v = max(0, min(CGFloat(size[i] - 1), e))
                at[i] = min(Int(v), max(0, size[i] - 2))
                part[i] = v - CGFloat(at[i])
            }
            var out = [CGFloat](repeating: 0, count: outs)
            for corner in 0..<(1 << size.count) {
                var w: CGFloat = 1, index = 0, step = 1
                for i in 0..<size.count { let up = corner >> i & 1; w *= up == 1 ? part[i] : 1 - part[i]; index += min(size[i] - 1, at[i] + up) * step; step *= size[i] }
                if w > 0 { for k in 0..<outs { out[k] += w * all[index * outs + k] } }
            }
            for k in 0..<outs { out[k] = decode[2 * k] + out[k] * (decode[2 * k + 1] - decode[2 * k]) }
            return out
        case .code(let all):
            var s = x
            Self.run(all, &s)
            let n = range.count / 2
            return n > 0 && s.count > n ? Array(s[(s.count - n)...]) : s
        }
    }
    /// A little language with a stack; true is 1 and false 0.
    private static func run(_ all: [Word], _ s: inout [CGFloat]) {
        var i = 0
        func pop() -> CGFloat { s.popLast() ?? 0 }
        func two(_ f: (CGFloat, CGFloat) -> CGFloat) { let b = pop(), a = pop(); s.append(f(a, b)) }
        func one(_ f: (CGFloat) -> CGFloat) { s.append(f(pop())) }
        func whole(_ v: CGFloat) -> Int { v.isFinite ? Int(max(-2_147_483_648, min(2_147_483_647, v))) : 0 }
        func turn(_ v: CGFloat) -> CGFloat { var d = v * 180 / .pi; if d < 0 { d += 360 }; return d }
        while i < all.count {
            switch all[i] {
            case .number(let n): s.append(n)
            case .block(let a):
                if i + 1 < all.count, case .does("if") = all[i + 1] { if pop() != 0 { run(a, &s) }; i += 1 }
                else if i + 2 < all.count, case .block(let b) = all[i + 1], case .does("ifelse") = all[i + 2] { run(pop() != 0 ? a : b, &s); i += 2 }
            case .does(let w):
                switch w {
                case "add": two(+)
                case "sub": two(-)
                case "mul": two(*)
                case "div": two { $1 == 0 ? 0 : $0 / $1 }
                case "idiv": two { let b = whole($1); return b == 0 ? 0 : CGFloat(whole($0) / b) }
                case "mod": two { let b = whole($1); return b == 0 ? 0 : CGFloat(whole($0) % b) }
                case "neg": one { -$0 }
                case "abs": one { abs($0) }
                case "ceiling": one { $0.rounded(.up) }
                case "floor": one { $0.rounded(.down) }
                case "round": one { ($0 + 0.5).rounded(.down) }
                case "truncate", "cvi": one { $0.rounded(.towardZero) }
                case "cvr": break
                case "sqrt": one { max(0, $0).squareRoot() }
                case "sin": one { sin($0 * .pi / 180) }
                case "cos": one { cos($0 * .pi / 180) }
                case "atan": two { turn(atan2($0, $1)) }
                case "exp": two { let v = pow($0, $1); return v.isFinite ? v : 0 }
                case "ln": one { $0 > 0 ? log($0) : 0 }
                case "log": one { $0 > 0 ? log10($0) : 0 }
                case "eq": two { $0 == $1 ? 1 : 0 }
                case "ne": two { $0 != $1 ? 1 : 0 }
                case "gt": two { $0 > $1 ? 1 : 0 }
                case "ge": two { $0 >= $1 ? 1 : 0 }
                case "lt": two { $0 < $1 ? 1 : 0 }
                case "le": two { $0 <= $1 ? 1 : 0 }
                case "and": two { CGFloat(whole($0) & whole($1)) }
                case "or": two { CGFloat(whole($0) | whole($1)) }
                case "xor": two { CGFloat(whole($0) ^ whole($1)) }
                case "not": one { $0 == 0 ? 1 : $0 == 1 ? 0 : CGFloat(~whole($0)) }
                case "bitshift": two { let n = whole($1); return CGFloat(n >= 0 ? whole($0) << min(31, n) : whole($0) >> min(31, -n)) }
                case "true": s.append(1)
                case "false": s.append(0)
                case "pop": _ = pop()
                case "exch": let b = pop(), a = pop(); s += [b, a]
                case "dup": if let a = s.last { s.append(a) }
                case "copy": let n = whole(pop()); if n > 0, n <= s.count { s += s[(s.count - n)...] }
                case "index": let n = whole(pop()); if n >= 0, n < s.count { s.append(s[s.count - 1 - n]) }
                case "roll":
                    let by = whole(pop()), n = whole(pop())
                    if n > 0, n <= s.count { let t = Array(s[(s.count - n)...]), k = ((by % n) + n) % n; for j in 0..<n { s[s.count - n + (j + k) % n] = t[j] } }
                default: break
                }
            }
            i += 1
        }
    }
    /// Where along 0…1 of its first number it bends or jumps: what lies between two of these is smooth.
    func bends(_ a: CGFloat, _ b: CGFloat) -> [CGFloat] {
        switch kind {
        case .stitched(let all, let cuts, let encode): cuts.filter { $0 > min(a, b) && $0 < max(a, b) } + all.indices.flatMap { i -> [CGFloat] in
            let from = i == 0 ? domain[0] : cuts[i - 1], to = i == cuts.count ? domain[1] : cuts[i]
            guard 2 * i + 1 < encode.count, to > from, encode[2 * i] != encode[2 * i + 1] else { return [] }
            return all[i].bends(encode[2 * i], encode[2 * i + 1]).map { from + ($0 - encode[2 * i]) / (encode[2 * i + 1] - encode[2 * i]) * (to - from) }
        }
        case .many(let all): all.flatMap { $0.bends(a, b) }
        case .sampled(let size, _, _, _, _) where size.count == 1 && size[0] <= 256: (1..<max(2, size[0] - 1)).map { domain[0] + (domain[1] - domain[0]) * CGFloat($0) / CGFloat(max(1, size[0] - 1)) }
        default: []
        }
    }
    /// Whether it goes straight from one value to another.
    var isStraight: Bool { switch kind { case .power(_, _, let n): n == 1; case .stitched(let all, _, _): all.allSatisfy(\.isStraight); case .many(let all): all.allSatisfy(\.isStraight); case .same: true; case .sampled(let size, _, _, _, _): size.count == 1 && size[0] <= 256; default: false } }
}
/// Numbers of so many bits, one after the other.
struct PDFBits {
    let b: [UInt8]
    var at = 0, held = 0, bits = 0
    init(_ b: [UInt8]) { self.b = b }
    var isOver: Bool { at >= b.count && bits <= 0 }
    mutating func take(_ n: Int) -> Int {
        while bits < n { held = (held << 8 | (at < b.count ? Int(b[at]) : 0)) & 0xFF_FFFF_FFFF; at += 1; bits += 8 }
        bits -= n
        return held >> bits & (1 << n - 1)
    }
    mutating func align() { bits = 0 }
}

/// What the numbers of a colour mean.
@_spi(Modules) public indirect enum PDFSpace {
    case gray, rgb, cmyk, calGray([CGFloat], CGFloat), calRGB([CGFloat], [CGFloat], [CGFloat]), lab([CGFloat], [CGFloat]), icc(ICCProfile, PDFSpace), indexed(PDFSpace, Int, [UInt8]), tint(Int, PDFSpace, PDFFunction, [String]), pattern(PDFSpace?)

    public static func read(_ t: PDFThing?, _ has: PDFDict?, deep: Int = 0) -> PDFSpace? {
        guard deep < 8, let t else { return nil }
        let spaces = has?.dict("ColorSpace")
        if let n = t.name {
            switch n {
            case "DeviceGray", "G", "CalGray": return spaces?["DefaultGray"].flatMap { read($0, nil, deep: deep + 1) } ?? .gray
            case "DeviceRGB", "RGB", "CalRGB": return spaces?["DefaultRGB"].flatMap { read($0, nil, deep: deep + 1) } ?? .rgb
            case "DeviceCMYK", "CMYK", "CalCMYK": return spaces?["DefaultCMYK"].flatMap { read($0, nil, deep: deep + 1) } ?? .cmyk
            case "Pattern": return .pattern(nil)
            default: return spaces?[n].flatMap { $0.name == n ? nil : read($0, has, deep: deep + 1) }
            }
        }
        guard let l = t.list, let file = Optional(has?.file), let kind = l.items.first.flatMap({ file?.real($0) ?? $0 })?.name else { return nil }
        func at(_ i: Int) -> PDFThing? { i < l.items.count ? file?.real(l.items[i]) ?? PDFFile.bare(l.items[i]) : nil }
        let d = at(1)?.dict
        switch kind {
        case "CalGray": return .calGray(d?.numbers("WhitePoint") ?? [0.9505, 1, 1.089], d?.number("Gamma") ?? 1)
        case "CalRGB": return .calRGB(d?.numbers("WhitePoint") ?? [0.9505, 1, 1.089], d?.numbers("Gamma") ?? [1, 1, 1], d?.numbers("Matrix") ?? [1, 0, 0, 0, 1, 0, 0, 0, 1])
        case "Lab": return .lab(d?.numbers("WhitePoint") ?? [0.9642, 1, 0.8249], d?.numbers("Range") ?? [-100, 100, -100, 100])
        case "ICCBased":
            guard case .stream(let s)? = at(1) else { return nil }
            let n = s.dict.whole("N") ?? 3, other = s.dict["Alternate"].flatMap { read($0, has, deep: deep + 1) } ?? (n == 1 ? .gray : n == 4 ? .cmyk : .rgb)
            guard let b = s.bytes, let p = ICCProfile(b), p.count == n else { return other.count == n ? other : n == 1 ? .gray : n == 4 ? .cmyk : .rgb }
            return p.isPlain ? .rgb : .icc(p, n == 1 ? .gray : n == 4 ? .cmyk : .rgb)
        case "Indexed", "I":
            guard let base = read(at(1), has, deep: deep + 1), let top = at(2)?.whole else { return nil }
            let b: [UInt8] = switch at(3) { case .text(let b)?: b; case .stream(let s)?: s.bytes ?? []; default: [] }
            return .indexed(base, max(0, min(255, top)), b)
        case "Separation", "DeviceN":
            let names = kind == "DeviceN" ? at(1)?.list?.items.compactMap { (file?.real($0) ?? $0).name } ?? [] : [at(1)?.name ?? ""]
            guard let other = read(at(2), has, deep: deep + 1), let f = PDFFunction.read(at(3)) else { return nil }
            return .tint(names.count, other, f, names)
        case "Pattern": return .pattern(at(1).flatMap { read($0, has, deep: deep + 1) })
        default: return read(.name(kind), has, deep: deep + 1)
        }
    }
    public var count: Int { switch self { case .gray, .calGray, .indexed: 1; case .rgb, .calRGB, .lab: 3; case .cmyk: 4; case .icc(let p, _): p.count; case .tint(let n, _, _, _): n; case .pattern(let b): b?.count ?? 0 } }
    /// The colour that holds as long as nobody says one.
    public var first: [CGFloat] { switch self { case .cmyk: [0, 0, 0, 1]; case .icc(let p, _) where p.count == 4: [0, 0, 0, 1]; case .tint(let n, _, _, _): [CGFloat](repeating: 1, count: n); case .lab(_, let r): [0, max(r[0], min(r[1], 0)), max(r[2], min(r[3], 0))]; default: [CGFloat](repeating: 0, count: count) } }
    /// What the least and the largest number of a picture's px stand for.
    public func decode(_ bits: Int) -> [CGFloat] { switch self { case .indexed: [0, CGFloat(1 << bits - 1)]; case .lab(_, let r): [0, 100] + r; default: (0..<count).flatMap { _ in [0, 1] as [CGFloat] } } }
    /// Red, green and blue in sRGB.
    public func rgb(_ v: [CGFloat]) -> (CGFloat, CGFloat, CGFloat) {
        func at(_ i: Int) -> CGFloat { i < v.count ? max(0, min(1, v[i])) : 0 }
        switch self {
        case .gray: return (at(0), at(0), at(0))
        case .rgb: return (at(0), at(1), at(2))
        case .cmyk: return CGColor.ofInks(at(0), at(1), at(2), at(3))
        case .calGray(let w, let g): let y = pow(at(0), g); return Self.seen(w[0] * y, w[1] * y, w[2] * y, w)
        case .calRGB(let w, let g, let m):
            guard m.count == 9, g.count == 3 else { return (at(0), at(1), at(2)) }
            let (a, b, c) = (pow(at(0), g[0]), pow(at(1), g[1]), pow(at(2), g[2]))
            return Self.seen(m[0] * a + m[3] * b + m[6] * c, m[1] * a + m[4] * b + m[7] * c, m[2] * a + m[5] * b + m[8] * c, w)
        case .lab(let w, let r):
            // What a file takes for the whole range of a and b becomes that of a profile, which goes from -128 to 128 (measured).
            func wide(_ i: Int) -> CGFloat { let (x, y) = (r[2 * i - 2], r[2 * i - 1]); return v.count > i && y > x ? (max(x, min(y, v[i])) - x) / (y - x) * 256 - 128 : 0 }
            return Self.ofLab(v.first ?? 0, wide(1), wide(2), w)
        case .icc(let p, _): return p.rgb(v)
        case .indexed(let base, let top, let all):
            let i = max(0, min(top, Int((v.first ?? 0).isFinite ? v.first ?? 0 : 0))), n = base.count, d = base.decode(8)
            return base.rgb((0..<n).map { k in let x = i * n + k < all.count ? CGFloat(all[i * n + k]) / 255 : 0; return d[2 * k] + x * (d[2 * k + 1] - d[2 * k]) })
        case .tint(_, let other, let f, let names): if names == ["None"] { return (1, 1, 1) }; return other.rgb(f.of(v))
        case .pattern(let b): return b?.rgb(v) ?? (0, 0, 0)
        }
    }
    public func color(_ v: [CGFloat]) -> CGColor {
        switch self {
        case .gray: return CGColor(gray: max(0, min(1, v.first ?? 0)), alpha: 1)
        case .tint(_, _, _, let names) where names.allSatisfy({ $0 == "None" }): return .clear
        default: let (r, g, b) = rgb(v); return CGColor(srgbRed: r, green: g, blue: b, alpha: 1)
        }
    }
    static func ofLab(_ l: CGFloat, _ a: CGFloat, _ b: CGFloat, _ w: [CGFloat]) -> (CGFloat, CGFloat, CGFloat) {
        let m = (l + 16) / 116
        func g(_ x: CGFloat) -> CGFloat { x >= 6.0 / 29 ? x * x * x : 108.0 / 841 * (x - 4.0 / 29) }
        return seen(w[0] * g(m + a / 500), w[1] * g(m), w[2] * g(m - b / 200), w)
    }
    /// What a colour by its light under one white is in sRGB, whose white is the same then.
    static func seen(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat, _ w: [CGFloat]) -> (CGFloat, CGFloat, CGFloat) {
        func cones(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> (CGFloat, CGFloat, CGFloat) { (0.8951 * x + 0.2664 * y - 0.1614 * z, -0.7502 * x + 1.7135 * y + 0.0367 * z, 0.0389 * x - 0.0685 * y + 1.0296 * z) }
        let (a, b, c) = cones(x, y, z), (u, v, t) = cones(w[0], w[1], w[2]), (p, q, r) = cones(0.95047, 1, 1.08883), (l, m, s) = (a * p / u, b * q / v, c * r / t)
        let X = 0.9869929 * l - 0.1470543 * m + 0.1599627 * s, Y = 0.4323053 * l + 0.5183603 * m + 0.0492912 * s, Z = -0.0085287 * l + 0.0400428 * m + 0.9684867 * s
        func to(_ v: CGFloat) -> CGFloat { max(0, min(1, CGColor.tone(v))) }
        return (to(3.2404542 * X - 1.5371385 * Y - 0.4985314 * Z), to(-0.9692660 * X + 1.8760108 * Y + 0.0415560 * Z), to(0.0556434 * X - 0.2040259 * Y + 1.0572252 * Z))
    }
}
extension CGColor {
    static func inks(_ c: [CGFloat]) -> [CGFloat] { Inks.of(c) }
    static func ofInks(_ c: CGFloat, _ m: CGFloat, _ y: CGFloat, _ k: CGFloat) -> (CGFloat, CGFloat, CGFloat) { Inks.colour(c, m, y, k) }
}

/// What a device makes of its numbers, as the International Color Consortium writes it down.
public final class ICCProfile: @unchecked Sendable {
    public let count: Int, bytes: [UInt8]
    private enum Curve { case power(CGFloat), table([CGFloat]), parts([CGFloat], Int) }
    private struct Table { var first: [Curve], grid: [Int], cells: [CGFloat], middle: [Curve], matrix: [CGFloat], last: [Curve], outs: Int }
    private var curves: [Curve] = [], matrix: [CGFloat] = [], table: Table?, lab = false
    private var tags: [String: (Int, Int)] = [:]
    public init?(_ b: [UInt8]) {
        bytes = b
        guard b.count > 132, String(decoding: b[36..<40], as: UTF8.self) == "acsp" else { return nil }
        switch String(decoding: b[16..<20], as: UTF8.self) { case "GRAY": count = 1; case "RGB ", "Lab ": count = 3; case "CMYK": count = 4; default: return nil }
        lab = String(decoding: b[20..<24], as: UTF8.self) == "Lab "
        for i in 0..<min(100, u32(128)) { let at = 132 + 12 * i; if at + 12 <= b.count { tags[String(decoding: b[at..<at + 4], as: UTF8.self)] = (u32(at + 4), u32(at + 8)) } }
        if let (at, _) = tags["A2B0"] ?? tags["A2B1"], count == 4 || tags["rTRC"] == nil && count == 3 { table = read(at); if table == nil { return nil } }
        else if count == 1 { guard let c = tags["kTRC"].flatMap({ curve($0.0)?.0 }) else { return nil }; curves = [c] }
        else {
            curves = ["rTRC", "gTRC", "bTRC"].compactMap { tags[$0].flatMap { curve($0.0)?.0 } }
            let all = ["rXYZ", "gXYZ", "bXYZ"].compactMap { tags[$0].map { at in (0..<3).map { fixed(at.0 + 8 + 4 * $0) } } }
            guard curves.count == 3, all.count == 3 else { return nil }
            matrix = (0..<3).flatMap { r in all.map { $0[r] } }
        }
    }
    /// A profile for a space that has a name: the places of its lights and the curve from a number to one.
    static func bytes(of s: CGColorSpace) -> [UInt8]? {
        func u32(_ v: Int) -> [UInt8] { [UInt8(v >> 24 & 255), UInt8(v >> 16 & 255), UInt8(v >> 8 & 255), UInt8(v & 255)] }
        func fixed(_ x: CGFloat) -> [UInt8] { u32(Int((x * 65536).rounded()) & 0xFFFF_FFFF) }
        func text(_ t: String) -> [UInt8] { let u = t.utf16.flatMap { [UInt8($0 >> 8), UInt8($0 & 255)] }; return Array("mluc".utf8) + u32(0) + u32(1) + u32(12) + Array("enUS".utf8) + u32(u.count) + u32(28) + u }
        func light(_ v: [CGFloat]) -> [UInt8] { Array("XYZ ".utf8) + u32(0) + v.flatMap(fixed) }
        func curve(_ c: Lights.Curve) -> [UInt8] {
            let (kind, all): (UInt8, [CGFloat]) = switch c { case .straight: (0, [1]); case .power(let g): (0, [g]); case .screen: (3, [2.4, 1 / 1.055, 0.055 / 1.055, 1 / 12.92, 0.04045]) }
            return Array("para".utf8) + u32(0) + [0, kind, 0, 0] + all.flatMap(fixed)
        }
        var tags: [(String, [UInt8])] = [("desc", text(s.title)), ("cprt", text("No rights reserved")), ("wtpt", light([0.9642, 1, 0.8249]))]
        if s.model == .monochrome { tags.append(("kTRC", curve((s.name as String? ?? "").contains("Linear") ? .straight : .screen))) }
        else if s.model == .rgb, let l = s.lights {
            let m = Lights.by(CGColor.eye, l.to)
            for (i, n) in ["r", "g", "b"].enumerated() { tags.append((n + "XYZ", light([m[i], m[3 + i], m[6 + i]]))) }
            for n in ["r", "g", "b"] { tags.append((n + "TRC", curve(l.curve))) }
        } else { return nil }
        var table = u32(tags.count), data: [UInt8] = []
        for (n, d) in tags {
            table += Array(n.utf8) + u32(132 + 12 * tags.count + data.count) + u32(d.count)
            data += d + [UInt8](repeating: 0, count: (4 - d.count % 4) % 4)
        }
        var out: [UInt8] = u32(128 + table.count + data.count) + u32(0)
        out += [4, 0, 0, 0]
        out += Array("mntr".utf8)
        out += Array((s.model == .rgb ? "RGB XYZ " : "GRAYXYZ ").utf8)
        out += [7, 0xEA, 0, 1, 0, 1, 0, 0, 0, 0, 0, 0]
        out += Array("acsp".utf8)
        out += [UInt8](repeating: 0, count: 68 - out.count)
        out += [0.9642, 1, 0.8249].flatMap(fixed)
        out += [UInt8](repeating: 0, count: 48)
        return out + table + data
    }
    /// What a profile calls itself: in words of one byte each, or in several languages.
    static func name(_ b: [UInt8]) -> String? {
        func n(_ i: Int) -> Int { i >= 0 && i + 4 <= b.count ? Int(b[i]) << 24 | Int(b[i + 1]) << 16 | Int(b[i + 2]) << 8 | Int(b[i + 3]) : 0 }
        func says(_ s: String, _ i: Int) -> Bool { i >= 0 && i + 4 <= b.count && Array(b[i..<i + 4]) == Array(s.utf8) }
        guard let e = (0..<min(100, n(128))).map({ 132 + 12 * $0 }).first(where: { says("desc", $0) }) else { return nil }
        let at = n(e + 4)
        if says("desc", at) { let from = at + 12, to = min(b.count, from + max(0, n(at + 8) - 1)); return from < to ? String(decoding: b[from..<to], as: UTF8.self) : nil }
        guard says("mluc", at), n(at + 8) > 0 else { return nil }
        let all = (0..<min(200, n(at + 8))).map { at + 16 + n(at + 12) * $0 }, one = all.first { says("enUS", $0) } ?? all[0], from = at + n(one + 8), to = min(b.count, from + n(one + 4))
        return from < to ? String(decoding: stride(from: from, to: to - 1, by: 2).map { UInt16(b[$0]) << 8 | UInt16(b[$0 + 1]) }, as: UTF16.self) : nil
    }
    private func u16(_ at: Int) -> Int { at >= 0 && at + 1 < bytes.count ? Int(bytes[at]) << 8 | Int(bytes[at + 1]) : 0 }
    private func u32(_ at: Int) -> Int { u16(at) << 16 | u16(at + 2) }
    private func fixed(_ at: Int) -> CGFloat { CGFloat(Int32(truncatingIfNeeded: u32(at))) / 65_536 }
    private func curve(_ at: Int) -> (Curve, Int)? {
        switch u32(at) {
        case 0x6375_7276:
            let n = u32(at + 8)
            guard n <= 65_536, at + 12 + 2 * n <= bytes.count else { return nil }
            return (n == 0 ? .power(1) : n == 1 ? .power(CGFloat(u16(at + 12)) / 256) : .table((0..<n).map { CGFloat(u16(at + 12 + 2 * $0)) / 65_535 }), (12 + 2 * n + 3) / 4 * 4)
        case 0x7061_7261:
            let k = u16(at + 8), n = [1, 3, 4, 5, 7]
            guard k < 5 else { return nil }
            return (.parts((0..<n[k]).map { fixed(at + 12 + 4 * $0) }, k), 12 + 4 * n[k])
        default: return nil
        }
    }
    private func read(_ at: Int) -> Table? {
        guard at + 32 <= bytes.count else { return nil }
        let ins = Int(bytes[at + 8]), outs = Int(bytes[at + 9])
        guard ins == count, outs == 3 else { return nil }
        switch u32(at) {
        case 0x6D66_7431, 0x6D66_7432:
            let wide = u32(at) == 0x6D66_7432, g = Int(bytes[at + 10]), n = wide ? u16(at + 48) : 256, m = wide ? u16(at + 50) : 256
            var p = at + (wide ? 52 : 48)
            func next() -> CGFloat { defer { p += wide ? 2 : 1 }; return wide ? CGFloat(u16(p)) / 65_535 : p < bytes.count ? CGFloat(bytes[p]) / 255 : 0 }
            func all(_ k: Int, _ n: Int) -> [Curve] { (0..<k).map { _ in .table((0..<n).map { _ in next() }) } }
            let cells = (0..<ins).reduce(outs) { a, _ in a * g }
            guard g > 1, n > 1, m > 1, cells < 1 << 22, p + cells <= bytes.count else { return nil }
            let first = all(ins, n), c = (0..<cells).map { _ in next() }
            // The older kind counts Lab to 0xFF00.
            return Table(first: first, grid: [Int](repeating: g, count: ins), cells: wide && lab ? c.map { $0 * 65_535 / 65_280 } : c, middle: [], matrix: [], last: all(outs, m), outs: outs)
        case 0x6D41_4220:
            let (b, m, mid, clut, a) = (u32(at + 12), u32(at + 16), u32(at + 20), u32(at + 24), u32(at + 28))
            func all(_ from: Int, _ n: Int) -> [Curve] { guard from > 0 else { return [] }; var p = at + from, out: [Curve] = []; for _ in 0..<n { guard let (c, s) = curve(p) else { break }; out.append(c); p += s }; return out.count == n ? out : [] }
            var t = Table(first: all(a, ins), grid: [], cells: [], middle: all(mid, outs), matrix: m > 0 ? (0..<12).map { fixed(at + m + 4 * $0) } : [], last: all(b, outs), outs: outs)
            if clut > 0 {
                t.grid = (0..<ins).map { Int(bytes[at + clut + $0]) }
                let n = t.grid.reduce(outs) { $0 * max(1, min(256, $1)) }, wide = bytes[at + clut + 16] == 2, p = at + clut + 20
                guard n < 1 << 22, p + n * (wide ? 2 : 1) <= bytes.count else { return nil }
                t.cells = (0..<n).map { wide ? CGFloat(u16(p + 2 * $0)) / 65_535 : CGFloat(bytes[p + $0]) / 255 }
            }
            return t
        default: return nil
        }
    }
    private static func of(_ c: Curve, _ x: CGFloat) -> CGFloat {
        switch c {
        case .power(let g): return g == 1 ? x : pow(max(0, x), g)
        case .table(let t): let p = max(0, min(1, x)) * CGFloat(t.count - 1), i = min(Int(p), t.count - 2); return t[i] + (t[i + 1] - t[i]) * (p - CGFloat(i))
        case .parts(let p, let k):
            let g = p[0], a = k > 0 ? p[1] : 1, b = k > 0 ? p[2] : 0
            switch k {
            case 0: return pow(max(0, x), g)
            case 1: return x >= -b / a ? pow(max(0, a * x + b), g) : 0
            case 2: return x >= -b / a ? pow(max(0, a * x + b), g) + p[3] : p[3]
            case 3: return x >= p[4] ? pow(max(0, a * x + b), g) : p[3] * x
            default: return x >= p[4] ? pow(max(0, a * x + b), g) + p[5] : p[3] * x + p[6]
            }
        }
    }
    /// Whether it is sRGB but for what nobody sees.
    public private(set) lazy var isPlain: Bool = count == 3 && table == nil && [[0.2, 0.5, 0.8], [1, 0, 0], [0, 1, 0], [0, 0, 1], [0.1, 0.1, 0.1], [1, 1, 1]].allSatisfy { v in let (r, g, b) = self.rgb(v); return abs(r - v[0]) < 0.006 && abs(g - v[1]) < 0.006 && abs(b - v[2]) < 0.006 }
    /// The numbers that make this light; nil where the profile is a table, which only goes one way.
    func numbers(_ xyz: [CGFloat]) -> [CGFloat]? {
        guard table == nil else { return nil }
        let strong = count == 1 ? [xyz[1]] : Lights.times(Lights.back(matrix), xyz)
        return zip(curves, strong).map { c, l in
            var low: CGFloat = 0, high: CGFloat = 1
            if Self.of(c, 0) >= l { return 0 }
            if Self.of(c, 1) <= l { return 1 }
            for _ in 0..<30 { let m = (low + high) / 2; if Self.of(c, m) < l { low = m } else { high = m } }
            return (low + high) / 2
        }
    }
    /// Its light under the white of D50.
    private func light(_ v: [CGFloat]) -> (CGFloat, CGFloat, CGFloat) {
        func at(_ i: Int) -> CGFloat { i < v.count ? max(0, min(1, v[i])) : 0 }
        guard let t = table else {
            if count == 1 { let y = Self.of(curves[0], at(0)); return (0.9642 * y, y, 0.8249 * y) }
            let c = (0..<3).map { Self.of(curves[$0], at($0)) }
            return (matrix[0] * c[0] + matrix[1] * c[1] + matrix[2] * c[2], matrix[3] * c[0] + matrix[4] * c[1] + matrix[5] * c[2], matrix[6] * c[0] + matrix[7] * c[1] + matrix[8] * c[2])
        }
        var x = (0..<count).map { t.first.isEmpty ? at($0) : Self.of(t.first[$0], at($0)) }
        if !t.cells.isEmpty {
            let n = t.grid.count
            var o: [CGFloat] = [0, 0, 0], base = 0, steps = [Int](repeating: 0, count: n), parts = [CGFloat](repeating: 0, count: n), step = t.outs
            for i in stride(from: n - 1, through: 0, by: -1) { let p = max(0, min(1, x[i])) * CGFloat(t.grid[i] - 1), k = min(Int(p), max(0, t.grid[i] - 2)); base += k * step; parts[i] = p - CGFloat(k); steps[i] = t.grid[i] > 1 ? step : 0; step *= t.grid[i] }
            for corner in 0..<(1 << n) {
                var w: CGFloat = 1, at = base
                for i in 0..<n { if corner >> i & 1 == 1 { w *= parts[i]; at += steps[i] } else { w *= 1 - parts[i] } }
                if w > 0 { for k in 0..<3 { o[k] += w * t.cells[at + k] } }
            }
            x = o
        }
        if !t.middle.isEmpty { x = (0..<3).map { Self.of(t.middle[$0], x[$0]) } }
        if t.matrix.count == 12 { let m = t.matrix; x = (0..<3).map { m[3 * $0] * x[0] + m[3 * $0 + 1] * x[1] + m[3 * $0 + 2] * x[2] + m[9 + $0] } }
        if !t.last.isEmpty { x = (0..<3).map { Self.of(t.last[$0], x[$0]) } }
        guard lab else { let k: CGFloat = 1 + 32_767.0 / 32_768; return (x[0] * k, x[1] * k, x[2] * k) }
        let m = (x[0] * 100 + 16) / 116, a = x[1] * 255 - 128, b = x[2] * 255 - 128
        func g(_ x: CGFloat) -> CGFloat { x >= 6.0 / 29 ? x * x * x : 108.0 / 841 * (x - 4.0 / 29) }
        return (0.9642 * g(m + a / 500), g(m), 0.8249 * g(m - b / 200))
    }
    public func rgb(_ v: [CGFloat]) -> (CGFloat, CGFloat, CGFloat) { let (x, y, z) = light(v); return PDFSpace.seen(x, y, z, [0.9642, 1, 0.8249]) }
}
