import Foundation

// How the px of a bitmap lie in memory: of how many bits each part is, in which order, as whole numbers or as fractions, and in which space of
// colours. What is painted is R G B A in 8 bits, in sRGB and multiplied by the opacity; here it is brought there and back.

struct PixelKind {
    let bits: Int, each: Int, info: CGBitmapInfo
    var space: CGColorSpace?
    var isMask = false, decode: [CGFloat]?
    init(bits: Int, each: Int, info: CGBitmapInfo, space: CGColorSpace?, isMask: Bool = false, decode: [CGFloat]? = nil) { (self.bits, self.each, self.info, self.space, self.isMask, self.decode) = (bits, each, info, space, isMask, decode) }

    /// The kinds that a context may have.
    init?(bits: Int, space: CGColorSpace, info: UInt32) {
        let a = info & 0x1F, order = info & 0x7000, real = info & 0x100 != 0, skips = a == 5 || a == 6, one = a == 1 || a == 2
        guard info & 0xF0000 == 0, a < 8, space.model != .pattern, space.model != .indexed, space.model != .lab else { return nil }
        let each: Int
        switch (space.model, bits) {
        case (.rgb, 5): guard a == 6, !real, order == 0 || order == 0x1000 || order == 0x3000 else { return nil }; each = 16
        case (.rgb, 8): guard skips || one, !real, order == 0 || order == 0x2000 || order == 0x4000 else { return nil }; each = 32
        case (.rgb, 16): guard a == 1 || a == 5, order == 0 && !real || order == 0x1000 || order == 0x3000 else { return nil }; each = 64
        case (.rgb, 32): guard a == 1 || a == 5, real, order == 0 || order == 0x2000 || order == 0x4000 else { return nil }; each = 128
        case (.monochrome, 8): guard [0, 1, 5, 7].contains(a), !real, order == 0 else { return nil }; each = a == 0 || a == 7 ? 8 : 16
        case (.monochrome, 16): guard a == 0, order == 0 && !real || order == 0x1000 || order == 0x3000 else { return nil }; each = 16
        case (.monochrome, 32): guard a == 0, real, order == 0 || order == 0x2000 || order == 0x4000 else { return nil }; each = 32
        case (.cmyk, 8): guard a == 0, !real, order == 0 || order == 0x2000 || order == 0x4000 else { return nil }; each = 32
        case (.cmyk, 16): guard a == 0, order == 0 && !real || order == 0x1000 else { return nil }; each = 64
        case (.cmyk, 32): guard a == 0, real, order == 0 || order == 0x2000 else { return nil }; each = 128
        default: return nil
        }
        self.init(bits: bits, each: each, info: CGBitmapInfo(rawValue: info), space: space)
    }
    static let painted = PixelKind(bits: 8, each: 32, info: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), space: .rgb)
    /// As UIKit has them.
    static func drawn(opaque: Bool, wide: Bool) -> PixelKind {
        wide ? PixelKind(bits: 16, each: 64, info: CGBitmapInfo(rawValue: (opaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast).rawValue | 0x1100), space: CGColorSpace(name: CGColorSpace.extendedSRGB))
            : PixelKind(bits: 8, each: 32, info: CGBitmapInfo(rawValue: (opaque ? CGImageAlphaInfo.noneSkipFirst : .premultipliedFirst).rawValue | 0x2000), space: .rgb)
    }
    var isPainted: Bool { bits == 8 && each == 32 && !isMask && info.rawValue == CGImageAlphaInfo.premultipliedLast.rawValue && isPlain }
    /// A row goes on to the next 32 bytes.
    func row(_ width: Int) -> Int { ((width * each + 7) / 8 + 31) / 32 * 32 }

    var alpha: CGImageAlphaInfo { CGImageAlphaInfo(rawValue: info.rawValue & 0x1F) ?? .none }
    private var isFirst: Bool { [CGImageAlphaInfo.premultipliedFirst, .first, .noneSkipFirst].contains(alpha) }
    private var isLittle: Bool { info.rawValue & 0x7000 == (bits == 16 || bits == 5 ? 0x1000 : 0x2000) }
    private var isReal: Bool { info.rawValue & 0x100 != 0 }
    /// Whether colours beyond those of sRGB find room in it.
    var isBeyond: Bool { bits == 16 && isReal }
    /// Numbers that mean the same as those of the screen.
    var isPlain: Bool {
        guard let space else { return true }
        guard space.own == nil else { return false }
        let n = space.name as String? ?? ""
        return space.model == .monochrome ? !n.contains("Linear") : ["kCGColorSpaceSRGB", "kCGColorSpaceDeviceRGB", "kCGColorSpaceExtendedSRGB", "kCGColorSpaceGenericRGB"].contains(n)
    }
    /// A context keeps the opacity where its pictures skip it.
    var whole: PixelKind {
        let a = info.rawValue & 0x1F
        return bits > 5 && space?.model == .rgb && (a == 5 || a == 6) ? PixelKind(bits: bits, each: each, info: CGBitmapInfo(rawValue: info.rawValue - 4), space: space) : self
    }
    /// Where the painter can read and write them by itself.
    var packed: Painter.Packed? { bits == 8 && each == 32 && !isMask && decode == nil && space?.model != .cmyk && isPlain ? Painter.Packed(info) : nil }

    private static func half(_ h: UInt16) -> CGFloat { CGFloat(Float16(bitPattern: h)) }
    /// One part, a fraction of the whole; `at` is where its px begins, `i` which one it is in memory.
    private func part(_ p: UnsafePointer<UInt8>, _ x: Int, _ i: Int) -> CGFloat {
        switch bits {
        case 8:
            let at = x * each / 8
            return CGFloat(p[at + (isLittle && each == 32 ? 3 - i : i)]) / 255
        case 16:
            let at = x * each / 8 + 2 * i, v = isLittle ? UInt16(p[at + 1]) << 8 | UInt16(p[at]) : UInt16(p[at]) << 8 | UInt16(p[at + 1])
            return isReal ? Self.half(v) : CGFloat(v) / 65535
        case 32:
            let at = x * each / 8 + 4 * i, v = isLittle ? UInt32(p[at + 3]) << 24 | UInt32(p[at + 2]) << 16 | UInt32(p[at + 1]) << 8 | UInt32(p[at]) : UInt32(p[at]) << 24 | UInt32(p[at + 1]) << 16 | UInt32(p[at + 2]) << 8 | UInt32(p[at + 3])
            return isReal ? CGFloat(Float(bitPattern: v)) : CGFloat(v) / 4294967295
        case 5:
            let at = x * 2, v = isLittle ? Int(p[at + 1]) << 8 | Int(p[at]) : Int(p[at]) << 8 | Int(p[at + 1]), six = info.rawValue & 0xF0000 == 0x20000
            if i == 0 { return isFirst ? CGFloat(v >> 15) : CGFloat(v >> 11 & 31) / 31 }
            let k = isFirst ? i - 1 : i
            return six ? k == 1 ? CGFloat(v >> 5 & 63) / 63 : CGFloat(v >> (k == 0 ? 11 : 0) & 31) / 31 : CGFloat(v >> ((2 - k) * 5 + (isFirst ? 0 : 1)) & 31) / 31
        case 10:
            let at = x * 4, v = info.rawValue & 0x7000 == 0x2000 ? UInt32(p[at + 3]) << 24 | UInt32(p[at + 2]) << 16 | UInt32(p[at + 1]) << 8 | UInt32(p[at]) : UInt32(p[at]) << 24 | UInt32(p[at + 1]) << 16 | UInt32(p[at + 2]) << 8 | UInt32(p[at + 3])
            return isFirst ? i == 0 ? CGFloat(v >> 30) / 3 : CGFloat(v >> UInt32(30 - 10 * i) & 1023) / 1023 : i == 3 ? CGFloat(v & 3) / 3 : CGFloat(v >> UInt32(22 - 10 * i) & 1023) / 1023
        case 1, 2, 4:
            let bit = (x * (each / bits) + i) * bits
            return CGFloat(Int(p[bit / 8]) >> (8 - bits - bit % 8) & (1 << bits - 1)) / CGFloat(1 << bits - 1)
        default: unready("a CGImage with \(bits) bits a part")
        }
    }
    /// What any memory has as R G B A, multiplied by the opacity.
    func read(_ p: UnsafePointer<UInt8>, _ width: Int, _ height: Int, row: Int) -> [UInt8] {
        if let k = packed {
            let (r, g, b, a) = k.order
            return [UInt8](unsafeUninitializedCapacity: width * height * 4) { all, count in
                var o = all.baseAddress!
                for y in 0..<height {
                    var q = p + y * row
                    switch k.alpha {
                    case .multiplied: for _ in 0..<width { (o[0], o[1], o[2], o[3]) = (q[r], q[g], q[b], q[a]); o += 4; q += 4 }
                    case .none: for _ in 0..<width { (o[0], o[1], o[2], o[3]) = (q[r], q[g], q[b], 255); o += 4; q += 4 }
                    case .apart:
                        for _ in 0..<width {
                            let n = Int(q[a])
                            func times(_ v: UInt8) -> UInt8 { UInt8((Int(v) * n * 2 + 255) / 510) }
                            (o[0], o[1], o[2], o[3]) = (times(q[r]), times(q[g]), times(q[b]), q[a]); o += 4; q += 4
                        }
                    }
                }
                count = width * height * 4
            }
        }
        var out = [UInt8](repeating: 255, count: width * height * 4)
        let n = isMask ? 1 : space?.numberOfComponents ?? 1, all = each / max(1, bits == 5 || bits == 10 ? 1 : bits), has = isMask || alpha == .alphaOnly ? false : [.premultipliedLast, .premultipliedFirst, .last, .first].contains(alpha)
        let first = isFirst ? 1 : 0, at = isFirst ? 0 : n, apart = alpha == .last || alpha == .first, plain = isPlain, table = space?.model == .indexed, most = CGFloat(1 << min(bits, 16) - 1)
        guard bits == 5 || bits == 10 || all >= n + (has || first == 1 ? 1 : 0) else { unready("a CGImage with \(each) bits a pixel") }
        func byte(_ x: CGFloat) -> UInt8 { UInt8(max(0, min(255, (x * 255).rounded()))) }
        var c = [CGFloat](repeating: 0, count: n + 1), known: [CGFloat] = [], is_: (CGFloat, CGFloat, CGFloat) = (0, 0, 0)
        for y in 0..<height {
            let line = p + y * row
            var o = y * width * 4
            for x in 0..<width {
                for i in 0..<n {
                    c[i] = part(line, x, first + i)
                    if let d = decode, d.count > 2 * i + 1 { c[i] = d[2 * i] + c[i] * (d[2 * i + 1] - d[2 * i]) } else if table { c[i] *= most }
                }
                if isMask { let v = byte(1 - c[0]); (out[o], out[o + 1], out[o + 2], out[o + 3]) = (v, v, v, v); o += 4; continue }
                if alpha == .alphaOnly { (out[o], out[o + 1], out[o + 2], out[o + 3]) = (0, 0, 0, byte(c[0])); o += 4; continue }
                let a = has ? max(0, min(1, part(line, x, at))) : 1
                if !plain || n == 4 || table {
                    if has, !apart, a > 0 { for i in 0..<n { c[i] /= a } }
                    c[n] = 1
                    if c != known { let v = CGColor(space!, c).rgba; is_ = (v.red, v.green, v.blue); known = c }
                    (out[o], out[o + 1], out[o + 2], out[o + 3]) = (byte(min(1, is_.0) * a), byte(min(1, is_.1) * a), byte(min(1, is_.2) * a), byte(a))
                } else {
                    let k = has && apart ? a : 1
                    (out[o], out[o + 1], out[o + 2], out[o + 3]) = (byte(c[0] * k), byte(c[n == 1 ? 0 : 1] * k), byte(c[n == 1 ? 0 : 2] * k), byte(a))
                }
                o += 4
            }
        }
        return out
    }

    /// R G B A, multiplied by the opacity, as this kind of memory has it.
    func write(_ px: [UInt8], to p: UnsafeMutablePointer<UInt8>, _ width: Int, _ height: Int, row: Int) {
        if let k = packed {
            let (r, g, b, a) = k.order
            return px.withUnsafeBufferPointer { all in
                var q = all.baseAddress!
                for y in 0..<height { var o = p + y * row; for _ in 0..<width { (o[r], o[g], o[b], o[a]) = (q[0], q[1], q[2], q[3]); o += 4; q += 4 } }
            }
        }
        let n = space?.numberOfComponents ?? 1, first = isFirst ? 1 : 0, has = [CGImageAlphaInfo.premultipliedLast, .premultipliedFirst, .last, .first].contains(alpha), skips = alpha == .noneSkipLast || alpha == .noneSkipFirst
        let weights = Self.grays, plain = isPlain
        var known: (UInt8, UInt8, UInt8, UInt8)?, is_ = [CGFloat](repeating: 0, count: n + 1)
        func put(_ line: UnsafeMutablePointer<UInt8>, _ x: Int, _ i: Int, _ v: CGFloat) {
            switch bits {
            case 8: let at = x * each / 8; line[at + (isLittle && each == 32 ? 3 - i : i)] = UInt8(max(0, min(255, (v * 255).rounded())))
            case 16:
                let at = x * each / 8 + 2 * i, b = isReal ? Float16(v).bitPattern : UInt16(max(0, min(65535, (v * 65535).rounded())))
                (line[at], line[at + 1]) = isLittle ? (UInt8(b & 255), UInt8(b >> 8)) : (UInt8(b >> 8), UInt8(b & 255))
            default:
                let at = x * each / 8 + 4 * i, b = Float(v).bitPattern
                for k in 0..<4 { line[at + (isLittle ? k : 3 - k)] = UInt8(truncatingIfNeeded: b >> UInt32(8 * k)) }
            }
        }
        for y in 0..<height {
            let line = p + y * row
            var i = y * width * 4
            for x in 0..<width {
                let now = (px[i], px[i + 1], px[i + 2], px[i + 3]), a = CGFloat(now.3) / 255
                i += 4
                if alpha == .alphaOnly { line[x] = now.3; continue }
                if known == nil || known! != now {
                    known = now
                    if plain && n == 3 || a == 0 { (is_[0], is_[n == 1 ? 0 : 1], is_[n == 1 ? 0 : 2]) = (CGFloat(now.0) / 255, CGFloat(now.1) / 255, CGFloat(now.2) / 255); if n == 4 { is_[3] = 0 } }
                    else {
                        let (r, g, b) = (CGFloat(now.0) / 255 / a, CGFloat(now.1) / 255 / a, CGFloat(now.2) / 255 / a)
                        if n == 1 {
                            let light = now.0 == now.1 && now.1 == now.2 ? CGColor.light(r) : weights.0 * CGColor.light(r) + weights.1 * CGColor.light(g) + weights.2 * CGColor.light(b)
                            is_[0] = (plain ? CGColor.tone(light) : light) * a
                        } else {
                            let c = CGColor(.rgb, [r, g, b, 1]).converted(to: space!, intent: .defaultIntent, options: nil)!.components!
                            for k in 0..<n { is_[k] = c[k] * a }
                        }
                    }
                    is_[n] = a
                }
                if bits == 5 {
                    let v = is_[0..<3].reduce(0) { $0 << 5 | Int(max(0, min(31, ($1 * 31).rounded()))) }
                    (line[2 * x], line[2 * x + 1]) = isLittle ? (UInt8(v & 255), UInt8(v >> 8)) : (UInt8(v >> 8), UInt8(v & 255))
                    continue
                }
                for k in 0..<n { put(line, x, first + k, is_[k]) }
                if has || skips { put(line, x, first == 1 ? 0 : n, a) }
            }
        }
    }
    /// How much of each light of sRGB is in a gray that is as light.
    static let grays: (CGFloat, CGFloat, CGFloat) = (0.22249, 0.71689, 0.06062)
}
