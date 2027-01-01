@_spi(Modules) import CoreGraphics

// Pictures as files: what the painter packs gets its heads and notes here, and the kinds that it doesn't know are made from px.

private func big(_ n: Int, _ count: Int = 4) -> [UInt8] { (0..<count).map { UInt8(truncatingIfNeeded: n >> (8 * (count - 1 - $0))) } }
private func little(_ n: Int, _ count: Int = 4) -> [UInt8] { (0..<count).map { UInt8(truncatingIfNeeded: n >> (8 * $0)) } }

/// One picture with all that is to be said of it.
struct Shown {
    var image: CGImage, looks: [String: Any]
    func said(_ k: String) -> [String: Any] { Notes.said(looks[k]) }
    var isClear: Bool { ![CGImageAlphaInfo.none, .noneSkipLast, .noneSkipFirst].contains(image.alphaInfo) }
    var turned: Int? { (number(looks["Orientation"]) ?? number(said("{TIFF}")["Orientation"])).map { Int($0) } }
    /// Px for each inch.
    var dense: (x: Double, y: Double)? { number(looks["DPIWidth"]).map { ($0, number(looks["DPIHeight"]) ?? $0) } }
    /// What the block of a camera says of it; `own` are the numbers of px for an inch.
    func notes(own: Bool) -> (tiff: [String: Any], exif: [String: Any], gps: [String: Any]) {
        var t = said("{TIFF}"), e = said("{Exif}")
        t["Orientation"] = turned
        if own, let d = dense { (t["XResolution"], t["YResolution"], t["ResolutionUnit"]) = (d.x, d.y, 2) }
        let a = said("{IPTC}")
        if let w = a["Caption/Abstract"], t["ImageDescription"] == nil { t["ImageDescription"] = w }
        (e["ColorSpace"], e["PixelXDimension"], e["PixelYDimension"]) = (1, image.width, image.height)
        return (t, e, said("{GPS}"))
    }
    /// What agencies are told, with what the camera said of the same.
    func agency(times: Bool) -> [String: Any] {
        var a = said("{IPTC}")
        let t = said("{TIFF}"), e = said("{Exif}")
        if let w = t["Artist"], a["Byline"] == nil { a["Byline"] = [w] }
        if let w = t["ImageDescription"], a["Caption/Abstract"] == nil { a["Caption/Abstract"] = w }
        if times { for (k, day, hour) in [("DateTimeOriginal", "DateCreated", "TimeCreated"), ("DateTimeDigitized", "DigitalCreationDate", "DigitalCreationTime")] { if let p = (e[k] as? String)?.split(separator: " "), p.count == 2, a[day] == nil { (a[day], a[hour]) = (p[0].filter { $0 != ":" }, p[1].filter { $0 != ":" }) } } }
        return a
    }
    /// On white, or on what is asked for.
    var flat: CGImage { isClear || looks["kCGImageDestinationBackgroundColor"] != nil ? image.laid(on: looks["kCGImageDestinationBackgroundColor"].map { $0 as! CGColor } ?? CGColor(red: 1, green: 1, blue: 1, alpha: 1)) : image }
    /// R G B A, where colours aren't multiplied by the opacity.
    func apart() -> [UInt8] {
        var b = image.pixels
        for i in stride(from: 3, to: b.count, by: 4) where b[i] != 255 && b[i] != 0 { let a = Int(b[i]); for k in 1...3 { b[i - k] = UInt8(min(255, (Int(b[i - k]) * 255 + a / 2) / a)) } }
        return b
    }
}

enum Files {
    static func jpeg(_ s: Shown) -> Data {
        // Steps that grow with how little is asked for; the shapes of the two tables are always the same.
        let q = max(0, min(1, number(s.looks["kCGImageDestinationLossyCompressionQuality"]) ?? 0.75)), known: [(Double, Double)] = [(0, 4), (0.25, 2.7), (0.5, 0.8), (0.75, 0.28), (0.8, 0.23), (1, 0.01)]
        let i = max(1, known.firstIndex { q <= $0.0 }!), (a, b) = (known[i - 1], known[i]), k = a.1 + (b.1 - a.1) * (q - a.0) / (b.0 - a.0)
        func table(_ t: [Double]) -> [UInt8] { t.map { UInt8(max(1, min(255, ($0 * k).rounded()))) } }
        let steps: [Double] = [7, 7, 12, 17, 23, 29, 35, 42, 49, 55, 55, 55, 55], light = (0..<64).map { steps[max(1, $0 / 8) + max(1, $0 % 8) - 2] }
        var color = [Double](repeating: 57.5, count: 64)
        for (at, v) in [(0, 8.5), (1, 9), (2, 14), (3, 24), (8, 9), (9, 13), (10, 13), (11, 39), (16, 14), (17, 13), (18, 32), (24, 24), (25, 39)] { color[at] = v }
        let file = [UInt8](Painter.jpeg(s.flat, light: table(light), color: table(color))), n = s.notes(own: false), d = s.dense.map { (Int($0.x), Int($0.y)) } ?? (72, 72), agency = Notes.agency(s.agency(times: true))
        let block = Array("Exif\0\0".utf8) + Notes.block(n.tiff, n.exif, n.gps)
        var out: [UInt8] = [0xFF, 0xD8, 0xFF, 0xE0, 0, 16] + Array("JFIF\0".utf8) + [1, 1, 0]
        out += big(d.0, 2) + big(d.1, 2) + [0, 0]
        if block.count < 65_534 { out += [0xFF, 0xE1] + big(block.count + 2, 2) + block }
        if !agency.isEmpty, agency.count < 65_000 { let even = agency.count % 2; out += [0xFF, 0xED] + big(agency.count + even + 28, 2) + Array("Photoshop 3.0\0".utf8) + Array("8BIM".utf8) + [4, 4, 0, 0] + big(agency.count) + agency + [UInt8](repeating: 0, count: even) }
        return Data(out + file.dropFirst(20))
    }

    // MARK: PNG

    private static let sums: [UInt32] = (0..<256).map { n in (0..<8).reduce(UInt32(n)) { c, _ in c & 1 == 1 ? c >> 1 ^ 0xEDB8_8320 : c >> 1 } }
    private static func chunk(_ name: String, _ d: [UInt8]) -> [UInt8] {
        let all = Array(name.utf8) + d
        var c: UInt32 = 0xFFFF_FFFF
        for b in all { c = c >> 8 ^ sums[Int((c ^ UInt32(b)) & 255)] }
        return big(d.count) + all + big(Int(~c))
    }
    private static func chunks(_ b: [UInt8]) -> [(name: String, data: ArraySlice<UInt8>)] {
        var i = 8, out: [(String, ArraySlice<UInt8>)] = []
        while i + 12 <= b.count { let n = Int(b[i]) << 24 | Int(b[i + 1]) << 16 | Int(b[i + 2]) << 8 | Int(b[i + 3]); out.append((String(decoding: b[i + 4..<i + 8], as: UTF8.self), b[i + 8..<i + 8 + n])); i += 12 + n }
        return out
    }
    static func png(_ all: [Shown], _ whole: [String: Any]) -> Data {
        func file(_ s: Shown) -> [(name: String, data: ArraySlice<UInt8>)] { chunks([UInt8](Painter.png(s.image, interlaced: number(s.said("{PNG}")["InterlaceType"]) == 1))) }
        let s = all[0], first = file(s), n = s.notes(own: true), a = s.agency(times: false), own = s.said("{PNG}")
        var out: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 13, 10, 26, 10] + chunk("IHDR", Array(first[0].data))
        if all.count > 1 { out += chunk("acTL", big(all.count) + big(Int(number(whole["LoopCount"]) ?? 0))) }
        out += chunk("sRGB", [0]) + chunk("eXIf", Notes.block(n.tiff, n.exif, n.gps))
        if let d = s.dense { out += chunk("pHYs", big(Int((d.x / 0.0254).rounded())) + big(Int((d.y / 0.0254).rounded())) + [1]) }
        for k in ["Title", "Author", "Description", "Copyright", "CreationTime", "Software", "Disclaimer", "Warning", "Source", "Comment"] { if let w = own[k] as? String { out += chunk("iTXt", Array((k == "CreationTime" ? "Creation Time" : k).utf8) + [0, 0, 0, 0, 0] + Array(w.utf8)) } }
        if !a.isEmpty { out += chunk("iTXt", Array("XML:com.adobe.xmp".utf8) + [0, 0, 0, 0, 0] + Notes.packet(a)) }
        for k in a.keys where !["Keywords", "Byline", "Caption/Abstract"].contains(k) { unready("writing \(k) of {IPTC} in a PNG") as Void }
        guard all.count > 1 else { for c in first where c.name != "IHDR" && c.name != "sRGB" { out += chunk(c.name, Array(c.data)) }; return Data(out) }
        var order = 0
        for (i, s) in all.enumerated() {
            // All of them have the size and the kind of px of the first.
            let c = i == 0 ? first : file(s), t = number(s.said("{PNG}")["DelayTime"]) ?? number(s.said("{PNG}")["UnclampedDelayTime"]) ?? 0.1
            guard c[0].data.elementsEqual(first[0].data) else { unready("a PNG that moves, of pictures that are not alike") }
            var frame = big(order)
            frame += c[0].data.prefix(8)
            frame += big(0) + big(0)
            frame += big(Int((t * 1000).rounded()), 2) + big(1000, 2)
            out += chunk("fcTL", frame + [0, 0])
            order += 1
            for d in c where d.name == "IDAT" { if i == 0 { out += chunk("IDAT", Array(d.data)) } else { out += chunk("fdAT", big(order) + d.data); order += 1 } }
        }
        return Data(out + chunk("IEND", []))
    }

    // MARK: GIF

    static func gif(_ all: [Shown], _ whole: [String: Any]) -> Data {
        let w = all[0].image.width, h = all[0].image.height
        var out = Array("GIF89a".utf8) + little(w, 2) + little(h, 2), shared: [UInt8] = []
        for (i, s) in all.enumerated() {
            let (table, px, clear) = few(s.apart(), s.isClear), bits = max(1, (1...8).first { 1 << $0 >= table.count / 3 }!), full = table + [UInt8](repeating: 0, count: (3 << bits) - table.count), own = s.said("{GIF}")
            if i == 0 {
                shared = full
                out += [0xF0 | UInt8(bits - 1), 0, 0] + full
                let n = number(whole["LoopCount"]).map { Int($0) }
                if let n, n != 1 { out += [0x21, 0xFF, 11] + Array("NETSCAPE2.0".utf8) + [3, 1] + little(max(0, n - 1), 2) + [0] }
            }
            let t = number(own["UnclampedDelayTime"]) ?? number(own["DelayTime"]) ?? 0
            out += [0x21, 0xF9, 4, clear == nil ? 4 : 9] + little(Int((t * 100).rounded()), 2) + [UInt8(clear ?? 0), 0, 0x2C, 0, 0, 0, 0] + little(s.image.width, 2) + little(s.image.height, 2)
            out += full == shared ? [0] : [0x80 | UInt8(bits - 1)] + full
            out += packed(px, max(2, bits))
        }
        return Data(out + [0x3B])
    }
    /// At most 256 colours that are like those of the px: these themselves, or the middles of boxes around as many of them each.
    static func few(_ b: [UInt8], _ mayBeClear: Bool) -> (table: [UInt8], px: [UInt8], clear: Int?) {
        var often: [Int: Int] = [:], px = [UInt8](repeating: 0, count: b.count / 4), isClear = mayBeClear
        for i in stride(from: 0, to: b.count, by: 4) { if b[i + 3] == 0 { isClear = true } else { often[Int(b[i]) << 16 | Int(b[i + 1]) << 8 | Int(b[i + 2]), default: 0] += 1 } }
        let most = isClear ? 255 : 256
        var table: [UInt8] = [], of: [Int: UInt8] = [:]
        func part(_ c: Int, _ k: Int) -> Int { c >> (16 - 8 * k) & 255 }
        if often.count <= most { for (i, c) in often.keys.sorted().enumerated() { of[c] = UInt8(i); table += (0..<3).map { UInt8(part(c, $0)) } } }
        else {
            typealias Box = (all: [Int], axis: Int, wide: Int)
            func box(_ l: [Int]) -> Box {
                var best = (0, -1)
                for k in 0..<3 { var (a, z) = (255, 0); for c in l { let v = part(c, k); a = min(a, v); z = max(z, v) }; if z - a > best.1 { best = (k, z - a) } }
                return (l, best.0, best.1)
            }
            var boxes = [box(Array(often.keys))]
            while boxes.count < most, let at = boxes.indices.max(by: { boxes[$0].wide * boxes[$0].all.count < boxes[$1].wide * boxes[$1].all.count }), boxes[at].wide > 0 {
                let (l, k, _) = boxes[at], s = l.sorted { part($0, k) < part($1, k) }
                var m = s.count / 2
                // Those that are alike along it stay together.
                while m < s.count, part(s[m], k) == part(s[m - 1], k) { m += 1 }
                if m == s.count { m = s.count / 2; while m > 1, part(s[m], k) == part(s[m - 1], k) { m -= 1 } }
                boxes[at] = box(Array(s[..<m]))
                boxes.append(box(Array(s[m...])))
            }
            for (i, x) in boxes.enumerated() {
                var n = 0, sum = [0, 0, 0]
                for c in x.all { let o = often[c]!; n += o; for k in 0..<3 { sum[k] += part(c, k) * o }; of[c] = UInt8(i) }
                table += sum.map { UInt8(($0 + n / 2) / n) }
            }
        }
        let clear = isClear ? table.count / 3 : nil
        if isClear { table += [0, 0, 0] }
        for i in px.indices { let o = 4 * i; px[i] = b[o + 3] == 0 ? UInt8(clear!) : of[Int(b[o]) << 16 | Int(b[o + 1]) << 8 | Int(b[o + 2])]! }
        return (table, px, clear)
    }
    /// Codes for runs that came before, in blocks of at most 255 bytes.
    private static func packed(_ px: [UInt8], _ bits: Int) -> [UInt8] {
        let clear = 1 << bits
        var known = [Int32](repeating: -1, count: 1 << 20), used: [Int] = [], next = clear + 2, wide = bits + 1, held = 0, n = 0, bytes: [UInt8] = []
        func put(_ c: Int) { held |= c << n; n += wide; while n >= 8 { bytes.append(UInt8(held & 255)); held >>= 8; n -= 8 } }
        put(clear)
        var was = Int(px[0])
        for p in px.dropFirst() {
            let k = was << 8 | Int(p)
            if known[k] >= 0 { was = Int(known[k]); continue }
            put(was)
            if next < 4096 { known[k] = Int32(next); used.append(k); if next == 1 << wide { wide += 1 }; next += 1 }
            else { put(clear); for u in used { known[u] = -1 }; used = []; (next, wide) = (clear + 2, bits + 1) }
            was = Int(p)
        }
        put(was)
        put(clear + 1)
        if n > 0 { bytes.append(UInt8(held & 255)) }
        var out: [UInt8] = [UInt8(bits)]
        for i in stride(from: 0, to: bytes.count, by: 255) { let b = bytes[i..<min(bytes.count, i + 255)]; out.append(UInt8(b.count)); out += b }
        return out + [0]
    }

    // MARK: Without packing

    static func tiff(_ s: Shown) -> Data {
        let w = s.image.width, h = s.image.height, each = s.isClear ? 4 : 3, all = s.image.pixels
        var n = s.notes(own: true)
        // The file has the size and the colours in its own words.
        if s.said("{Exif}").isEmpty { n.exif = [:] } else { n.exif["ColorSpace"] = nil }
        var px = all
        if each == 3 { px = []; px.reserveCapacity(w * h * 3); for i in stride(from: 0, to: all.count, by: 4) { px += all[i..<i + 3] } }
        if px.count % 2 == 1 { px.append(0) }
        var t = n.tiff
        t["Orientation"] = s.turned ?? 1
        t["ResolutionUnit"] = t["ResolutionUnit"] ?? 2
        var more: [Notes.Field] = [(256, 4, 1, big(w)), (257, 4, 1, big(h)), (258, 3, each, (0..<each).flatMap { _ in big(8, 2) }), (259, 3, 1, big(1, 2)), (262, 3, 1, big(2, 2)), (273, 4, 1, big(8)), (277, 3, 1, big(each, 2)), (278, 4, 1, big(h)), (279, 4, 1, big(w * h * each))]
        if each == 4 { more.append((338, 3, 1, big(1, 2))) }
        let profile = CGColorSpace(name: CGColorSpace.sRGB)!.copyICCData()! as Data, agency = Notes.agency(s.agency(times: true))
        more.append((34675, 7, profile.count, [UInt8](profile)))
        if !agency.isEmpty { more.append((33723, 7, agency.count, agency)) }
        return Data(Notes.block(t, n.exif, n.gps, more: more, after: px))
    }
    static func bmp(_ s: Shown) -> Data {
        let w = s.image.width, h = s.image.height, clear = s.isClear, each = clear ? 4 : 3, row = (w * each + 3) / 4 * 4, head = clear ? 124 : 40, b = clear ? s.apart() : s.image.pixels
        var out = [0x42, 0x4D] + little(14 + head + row * h) + little(0) + little(14 + head) + little(head) + little(w) + little(h) + little(1, 2) + little(8 * each, 2) + little(clear ? 3 : 0) + little(row * h) + little(0) + little(0) + little(0) + little(0)
        if clear { out += little(0xFF0000) + little(0xFF00) + little(0xFF) + little(0xFF00_0000) + Array("BGRs".utf8) + [UInt8](repeating: 0, count: 48) + little(4) + little(0) + little(0) + little(0) }
        out.reserveCapacity(out.count + row * h)
        for y in (0..<h).reversed() {
            for x in 0..<w { let o = 4 * (y * w + x); out.append(b[o + 2]); out.append(b[o + 1]); out.append(b[o]); if clear { out.append(b[o + 3]) } }
            for _ in 0..<row - w * each { out.append(0) }
        }
        return Data(out)
    }
    static func pdf(_ all: [Shown]) -> Data {
        let d = NSMutableData(), c = CGContext(consumer: CGDataConsumer(data: d)!, mediaBox: nil, nil)!
        for s in all { var r = CGRect(x: 0, y: 0, width: s.image.width, height: s.image.height); c.beginPage(mediaBox: &r); c.draw(s.image, in: r); c.endPage() }
        c.closePDF()
        return d as Data
    }
}
