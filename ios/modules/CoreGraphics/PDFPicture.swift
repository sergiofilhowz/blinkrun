import Foundation

// The pictures in a file of PDF. One that is a file of its own (a JPEG) stays so until it is drawn; of the others the px are made then.

enum PDFPicture {
    static func make(_ x: PDFStream, _ has: PDFDict?) -> CGImage? {
        let d = x.dict
        guard let w = d.whole("Width"), let h = d.whole("Height"), w > 0, h > 0, w * h < 1 << 28 else { return nil }
        if d.bool("ImageMask") == true { return stencil(x, w, h) }
        guard let whole = plain(x, has, w, h) else { return nil }
        // What is seen of it: as much as another picture is light, or where one of one bit says so.
        let veil: CGImage?, filters: [ListFilter]
        if case .stream(let m)? = d["SMask"], let mw = m.dict.whole("Width"), let mh = m.dict.whole("Height"), let p = plain(m, nil, mw, mh) { (veil, filters) = (p, [.luminance]) }
        else if case .stream(let m)? = d["Mask"], let mw = m.dict.whole("Width"), let mh = m.dict.whole("Height") { (veil, filters) = (stencil(m, mw, mh), []) }
        else { return whole }
        guard let veil else { return whole }
        let (tw, th) = (max(w, veil.width), max(h, veil.height))
        return CGImage(width: tw, height: th) {
            let l = DisplayList(), r = CGRect(x: 0, y: 0, width: tw, height: th)
            l.image(whole, to: r)
            l.layer(blend: .destinationIn, filters: filters)
            l.image(veil, to: r)
            l.restore()
            return l
        }
    }
    /// A picture of one bit: where it paints.
    private static func stencil(_ x: PDFStream, _ w: Int, _ h: Int) -> CGImage? {
        guard let b = x.content, b.kind == .raw else { return nil }
        let row = (w + 7) / 8, other = x.dict.numbers("Decode")?.first == 1
        return CGImage(maskWidth: w, height: h, bitsPerComponent: 1, bitsPerPixel: 1, bytesPerRow: row, provider: CGDataProvider { var all = other ? b.bytes.map { ~$0 } : b.bytes; if all.count < row * h { all += [UInt8](repeating: 255, count: row * h - all.count) }; return Data(all) }, decode: nil, shouldInterpolate: false)
    }
    private static func plain(_ x: PDFStream, _ has: PDFDict?, _ w: Int, _ h: Int) -> CGImage? {
        let d = x.dict, space = d["ColorSpace"].flatMap { PDFSpace.read($0, has) }, decode = d.numbers("Decode"), hole = d["Mask"]?.list?.items.compactMap(\.whole)
        guard let c = x.content else { return nil }
        if c.kind == .JPEG2000 { unready("a picture of JPEG 2000 in a PDF") }
        if c.kind == .jpegEncoded {
            guard let i = CGImage(file: Data(c.bytes)) else { return nil }
            // A JPEG knows its colours, unless the file gives them another meaning.
            guard let head = Painter.header(Data(c.bytes)) else { return i }
            _ = head
            switch space { case .gray?, .rgb?, nil: if decode == nil || decode == space?.decode(8), hole == nil { return i }; default: break }
            let parts = jpegParts(c.bytes)
            guard let space, space.count != 4, parts == space.count else { return i }
            return CGImage(width: i.width, height: i.height, space: .rgb) { px(i.pixels, 4 - 0, i.width * 4, 8, i.width, i.height, space, decode, hole, each: space.count, step: 4) }
        }
        let space2 = space ?? .gray, bits = d.whole("BitsPerComponent") ?? 8, n = space2.count
        guard n > 0, [1, 2, 4, 8, 16].contains(bits) else { return nil }
        let row = (w * n * bits + 7) / 8
        // As it is where the painter can read it.
        if bits == 8, decode == nil || decode == space2.decode(8), hole == nil, c.bytes.count >= row * h {
            switch space2 {
            case .gray: return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: row, space: .gray, bitmapInfo: [], provider: CGDataProvider { Data(c.bytes) }, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
            case .rgb: return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 24, bytesPerRow: row, space: .rgb, bitmapInfo: [], provider: CGDataProvider { Data(c.bytes) }, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
            default: break
            }
        }
        return CGImage(width: w, height: h, space: .rgb) { px(c.bytes, 0, row, bits, w, h, space2, decode, hole, each: n, step: n) }
    }
    /// How many numbers a px of a JPEG has.
    private static func jpegParts(_ b: [UInt8]) -> Int {
        var i = 2
        while i + 9 < b.count { guard b[i] == 255 else { i += 1; continue }; let m = b[i + 1]; if m == 255 { i += 1; continue }; if (0xC0...0xCF).contains(m), m != 0xC4, m != 0xC8, m != 0xCC { return Int(b[i + 9]) }; if m == 0xD8 || (0xD0...0xD7).contains(m) { i += 2; continue }; i += 2 + Int(b[i + 2]) << 8 | Int(b[i + 3]) }
        return 3
    }
    /// Red, green, blue and opacity of every px, out of numbers of so many bits.
    private static func px(_ b: [UInt8], _ unused: Int, _ row: Int, _ bits: Int, _ w: Int, _ h: Int, _ space: PDFSpace, _ decode: [CGFloat]?, _ hole: [Int]?, each n: Int, step: Int) -> Data {
        var out = [UInt8](repeating: 255, count: w * h * 4)
        let most = CGFloat(1 << bits - 1), d = decode.flatMap { $0.count >= 2 * n ? $0 : nil } ?? space.decode(bits)
        func to(_ v: CGFloat) -> UInt8 { UInt8(max(0, min(255, (v * 255).rounded()))) }
        func value(_ k: Int, _ v: Int) -> CGFloat { d[2 * k] + CGFloat(v) / most * (d[2 * k + 1] - d[2 * k]) }
        // With one number for a px there are no more than so many colours.
        let table: [(UInt8, UInt8, UInt8)] = n == 1 && bits <= 8 ? (0..<(1 << bits)).map { let (r, g, b) = space.rgb([value(0, $0)]); return (to(r), to(g), to(b)) } : []
        var at = [Int](repeating: 0, count: n), last = [-1], color: (UInt8, UInt8, UInt8) = (0, 0, 0), seen: [Int: (UInt8, UInt8, UInt8)] = [:]
        for y in 0..<h {
            var i = y * row, have = 0, left = 0
            func next() -> Int {
                if bits == 8 { defer { i += 1 }; return i < b.count ? Int(b[i]) : 0 }
                if bits == 16 { defer { i += 2 }; return i + 1 < b.count ? Int(b[i]) << 8 | Int(b[i + 1]) : 0 }
                if left == 0 { have = i < b.count ? Int(b[i]) : 0; i += 1; left = 8 }
                left -= bits
                return have >> left & (1 << bits - 1)
            }
            for x in 0..<w {
                for k in 0..<n { at[k] = next() }
                i += step - n
                let o = (y * w + x) * 4
                if let hole, hole.count >= 2 * n, (0..<n).allSatisfy({ at[$0] >= hole[2 * $0] && at[$0] <= hole[2 * $0 + 1] }) { (out[o], out[o + 1], out[o + 2], out[o + 3]) = (0, 0, 0, 0); continue }
                if !table.isEmpty { color = table[at[0]] }
                else if at != last {
                    last = at
                    let key = at.reduce(0) { $0 << 8 | $1 >> max(0, bits - 8) }
                    if let c = seen[key] { color = c } else {
                        let (r, g, b) = space.rgb((0..<n).map { value($0, at[$0]) })
                        color = (to(r), to(g), to(b))
                        if seen.count < 1 << 16 { seen[key] = color }
                    }
                }
                (out[o], out[o + 1], out[o + 2]) = color
            }
        }
        return Data(out)
    }
}
