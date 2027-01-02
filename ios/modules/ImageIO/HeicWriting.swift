import Foundation
@_spi(Modules) import CoreGraphics

// Files of HEIC: the painter packs the px as H.265, and here they get the boxes that say what each part is, as Apple's writes them.

private func big(_ n: Int, _ count: Int = 4) -> [UInt8] { (0..<count).map { UInt8(truncatingIfNeeded: n >> (8 * (count - 1 - $0))) } }
private func box(_ name: String, _ parts: [UInt8]...) -> [UInt8] { let all = parts.flatMap { $0 }; return big(all.count + 8) + Array(name.utf8) + all }
private func marks(_ names: String) -> [UInt8] { Array(names.utf8) }

/// An item of a file: what it is, its bytes, and what is said of it.
private struct Item { var kind: String, data: [UInt8], isHidden = false, says: [[UInt8]] = [], ties: [(kind: String, to: [Int])] = [] }

extension Files {
    /// As far as one picture goes: a larger one is laid out of tiles.
    private static let tile = 512
    private static let clear = marks("urn:mpeg:hevc:2015:auxid:1") + [0]

    /// How coarse the colours are, for how good they are to be.
    private static func step(_ s: Shown) -> Int {
        guard let q = number(s.looks["kCGImageDestinationLossyCompressionQuality"]) else { return 18 }
        let known = [(0.0, 51.0), (0.25, 33), (0.5, 26), (0.75, 20), (1, 0)], v = max(0, min(1, q)), i = max(1, known.firstIndex { $0.0 >= v }!), (a, b) = (known[i - 1], known[i])
        return Int((a.1 + (b.1 - a.1) * (v - a.0) / (b.0 - a.0)).rounded())
    }
    private static func packed(_ s: Shown, tile: Int) -> (colors: Painter.Tiles, alpha: Painter.Tiles?) {
        if s.image.bitsPerComponent > 8 { unready("a HEIC picture of more than 8 bits") }
        let n = step(s)
        return Painter.photo(s.image, tile: tile, step: n, alpha: s.isClear ? max(0, n - 2) : nil, gray: s.isGray)
    }
    /// What its colours mean.
    private static func colors(_ s: Shown) -> [UInt8] {
        if let space = s.space { return box("colr", marks("prof"), s.isGray ? space.packed! : Samples.profile(space)!) }
        return box("colr", marks("nclx"), [0, 2, 0, 2, 0, 6, 0x80])
    }
    /// How it is turned and mirrored, which is done in this order.
    private static func turns(_ way: Int) -> [[UInt8]] {
        for (quarters, mirror) in (0..<4).flatMap({ q in [nil, 0, 1].map { (q, $0) } }) {
            var t = CGAffineTransform.identity
            for _ in 0..<quarters { t = t.concatenating(CGImage.upright(8)) }
            if let mirror { t = t.concatenating(CGImage.upright(mirror == 0 ? 4 : 2)) }
            if t == CGImage.upright(way) { return [box("irot", [UInt8(quarters)])] + (mirror.map { [box("imir", [UInt8($0)])] } ?? []) }
        }
        return [box("irot", [0])]
    }

    static func heic(_ all: [Shown], moves: [String: Any]?) -> Data {
        var items: [Item] = [], film: [(colors: Painter.Tiles, alpha: Painter.Tiles?)] = []
        for (k, one) in all.enumerated() {
            let s = one.kept, w = s.image.width, h = s.image.height
            // All pictures of one that moves are whole, and the first of them is an item too.
            if moves != nil { film.append(packed(s, tile: max(w, h))); if k > 0 { continue } }
            let p = moves == nil ? packed(s, tile: tile) : film[0], light = box("clli", [0, 203, 0, 64]), turned = turns(s.turned ?? 1)
            func size(_ w: Int, _ h: Int) -> [UInt8] { box("ispe", big(0), big(w), big(h)) }
            /// A picture or its opacity, whole or as tiles that nobody is to see alone.
            func add(_ p: Painter.Tiles, _ colors: [[UInt8]], _ depth: [[UInt8]]) -> Int {
                let config = box("hvcC", p.config)
                guard p.pictures.count > 1 else { items.append(Item(kind: "hvc1", data: p.pictures[0], says: colors + [size(w, h)] + depth + [config] + turned)); return items.count }
                let first = items.count + 1, columns = (w + tile - 1) / tile, wide = max(w, h) > 65535 ? 4 : 2
                for t in p.pictures { items.append(Item(kind: "hvc1", data: t, isHidden: true, says: colors.prefix(1) + [size(tile, tile), depth[0], config])) }
                items.append(Item(kind: "grid", data: [0, wide == 4 ? 1 : 0, UInt8(p.pictures.count / columns - 1), UInt8(columns - 1)] + big(w, wide) + big(h, wide), says: colors + [size(w, h)] + depth + turned, ties: [("dimg", Array(first..<first + p.pictures.count))]))
                return items.count
            }
            let own = add(p.colors, [colors(s), light], [box("pixi", big(0), s.isGray ? [1, 8] : [3, 8, 8, 8])])
            if let a = p.alpha { let i = add(a, [], [box("pixi", big(0), [1, 8]), box("auxC", big(0), clear)]); items[i - 1].ties.append(("auxl", [own])) }
            guard k == 0, !["{TIFF}", "{Exif}", "{GPS}", "{IPTC}", "Orientation", "DPIWidth"].allSatisfy({ s.looks[$0] == nil }) else { continue }
            let n = s.notes(own: true), a = s.agency(times: false)
            items.append(Item(kind: "Exif", data: big(6) + marks("Exif\0\0") + Notes.block([Notes.Page(tiff: n.tiff, exif: n.exif, gps: n.gps)]), ties: [("cdsc", [own])]))
            if !a.isEmpty { items.append(Item(kind: "mime", data: Notes.packet(a), ties: [("cdsc", [own])])) }
        }
        let isClear = film.first?.alpha != nil || items.contains { $0.ties.contains { $0.kind == "auxl" } }, primary = items.firstIndex { !$0.isHidden }! + 1
        let head = moves != nil ? box("ftyp", marks("msf1"), big(0), marks("mif1MiHBmsf1MiHEMiPrhevcmiafiso8heicMiAn")) : box("ftyp", marks("heic"), big(0), marks(isClear ? "mif1MiHEMiPrmiafMiHBheic" : "mif1MiPrmiafMiHBheic"))
        // Where everything lies is known once it is known how long all that is said is.
        let length = meta(items, primary, from: 0).count, rest = items.flatMap(\.data)
        var out = head + meta(items, primary, from: head.count + length + 8) + box("mdat", rest)
        if let moves { out += Self.film(film, all, moves, from: out.count) }
        return Data(out)
    }

    private static func meta(_ items: [Item], _ primary: Int, from start: Int) -> [UInt8] {
        var said: [[UInt8]] = [], places: [[UInt8]: Int] = [:], of: [UInt8] = [], at = start, lies: [UInt8] = [], named: [UInt8] = [], ties: [UInt8] = []
        for (k, i) in items.enumerated() {
            let id = big(k + 1, 2)
            named += box("infe", [2, 0, 0, i.isHidden ? 1 : 0], id, [0, 0], marks(i.kind), i.kind == "mime" ? marks("\0application/rdf+xml\0") : [0])
            lies += id + [0, 0, 0, 1] + big(at) + big(i.data.count)
            at += i.data.count
            for t in i.ties { ties += box(t.kind, id, big(t.to.count, 2), t.to.flatMap { big($0, 2) }) }
            guard !i.says.isEmpty else { continue }
            of += id + [UInt8(i.says.count)]
            for s in i.says {
                let n = places[s] ?? { said.append(s); places[s] = said.count; return said.count }()
                // What has to be understood to show it.
                of.append(UInt8(n) | (["colr", "hvcC", "irot", "imir", "auxC"].contains(String(decoding: s[4..<8], as: UTF8.self)) ? 0x80 : 0))
            }
        }
        var all = big(0) + box("hdlr", big(0), big(0), marks("pict"), big(0), big(0), big(0), [0])
        all += box("dinf", box("dref", big(0), big(1), box("url ", big(1))))
        all += box("pitm", big(0), big(primary, 2))
        all += box("iinf", big(0), big(items.count, 2), named)
        if !ties.isEmpty { all += box("iref", big(0), ties) }
        all += box("iprp", box("ipco", said.flatMap { $0 }), box("ipma", big(0), big(items.filter { !$0.says.isEmpty }.count), of))
        all += box("iloc", big(0), [0x44, 0], big(items.count, 2), lies)
        return box("meta", all)
    }

    /// The pictures once more as they follow each other, and beside them how opaque each is.
    private static func film(_ all: [(colors: Painter.Tiles, alpha: Painter.Tiles?)], _ looks: [Shown], _ whole: [String: Any], from start: Int) -> [UInt8] {
        let w = looks[0].image.width, h = looks[0].image.height
        for s in looks where s.image.width != w || s.image.height != h { unready("a HEICS of pictures that are not as large as the first") }
        let times = looks.map { s in Int(((number(s.said("{HEICS}")["UnclampedDelayTime"]) ?? number(s.said("{HEICS}")["DelayTime"]) ?? 0.1) * 1000).rounded()) }
        let once = times.reduce(0, +) * 600 / 1000, loops = Int(number(whole["LoopCount"]) ?? 1), long = loops == 0 ? 0xFFFF_FFFF : once * loops, now = Int(Date().timeIntervalSince1970) + 2_082_844_800, when = big(now) + big(now)
        let straight = [1, 0, 0, 0, 1, 0, 0, 0, 0x4000].flatMap { big($0 << 16) }
        var data: [UInt8] = [], tracks: [UInt8] = []
        for isAlpha in all[0].alpha == nil ? [false] : [false, true] {
            let packs = all.map { isAlpha ? $0.alpha! : $0.colors }, first = start + 8 + data.count
            var lies: [UInt8] = [], at = first, runs: [(Int, Int)] = []
            for p in packs { lies += big(at); at += p.pictures[0].count; data += p.pictures[0] }
            for t in times { if runs.last?.1 == t { runs[runs.count - 1].0 += 1 } else { runs.append((1, t)) } }
            let kind = isAlpha ? box("auxi", big(0), clear) : box("colr", marks("nclx"), [0, 2, 0, 2, 0, 6, 0])
            let entry = box("hvc1", [0, 0, 0, 0, 0, 0, 0, 1], [UInt8](repeating: 0, count: 16), big(w, 2), big(h, 2), big(72 << 16), big(72 << 16), big(0), [0, 1], [UInt8](repeating: 0, count: 32), [0, 24, 255, 255], box("hvcC", packs[0].config), box("ccst", big(0), [0x84, 0, 0, 0]), kind)
            let table = box("stbl", box("stsd", big(0), big(1), entry), box("stts", big(0), big(runs.count), runs.flatMap { big($0.0) + big($0.1) }), box("stsc", big(0), big(1), big(1), big(1), big(1)), box("stsz", big(0), big(0), big(packs.count), packs.flatMap { big($0.pictures[0].count) }), box("stco", big(0), big(packs.count), lies))
            let inner = box("minf", box("vmhd", big(1), big(0), big(0)), box("dinf", box("dref", big(0), big(1), box("url ", big(1)))), table)
            let media = box("mdia", box("mdhd", big(0), when, big(1000), big(times.reduce(0, +)), [0x55, 0xC4, 0, 0]), box("hdlr", big(0), big(0), marks(isAlpha ? "auxv" : "pict"), big(0), big(0), big(0), marks(isAlpha ? "Core Media Auxiliary Picture\0" : "Core Media Picture\0")), inner)
            let track = box("tkhd", big(isAlpha ? 5 : 7), when, big(isAlpha ? 2 : 1), big(0), big(long), [UInt8](repeating: 0, count: 16), straight, big(w << 16), big(h << 16))
            tracks += box("trak", track, box("edts", box("elst", big(loops == 1 ? 0 : 1), big(1), big(once), big(0), [0, 1, 0, 0])), isAlpha ? box("tref", box("auxl", big(1))) : [], media)
        }
        let head = box("mvhd", big(0), when, big(600), big(long), big(1 << 16), [1, 0, 0, 0], big(0), big(0), straight, [UInt8](repeating: 0, count: 24), big(3))
        return box("mdat", data) + box("moov", head, tracks)
    }
}
