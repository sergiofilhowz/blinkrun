import Foundation

// Files of HEIC: boxes in boxes, which say what each of its items is and where it lies. An item is a picture packed as H.265, or one that is laid
// out of others, such as the tiles of a photo; beside it may be how opaque it is, a small one, and what a camera says of it. In one that moves the
// pictures follow each other as in a film. The painter unpacks them once they are drawn.

/// Pictures that are packed alike: what holds for all, and where each of them is.
struct Packs { var config: [UInt8], places: [[Range<Int>]], starts: [Bool] = [] }
/// What the painter is to know of one picture.
struct Packed {
    var width: Int, height: Int, columns = 1, tile = (width: 0, height: 0), colors: Packs, alpha: Packs?
    /// How its colours are mixed, and whether its numbers go as far as they can, where the file says so.
    var matrix: Int?, isFull: Bool?, isMultiplied = false
    /// Which one it is of a film, as its pictures follow each other in the file.
    var number: Int?
}

/// An item, and what is said of it in the order in which it is done to it.
private struct Item { var kind = "", places: [Range<Int>] = [], says: [(name: String, r: Range<Int>)] = [], isHidden = false }

extension PictureFile {
    /// Each box in a part of the file, and what is in it.
    private func boxes(_ r: Range<Int>) -> [(name: String, r: Range<Int>)] {
        var out: [(String, Range<Int>)] = [], i = r.lowerBound
        while i + 8 <= r.upperBound {
            var n = big(i, 4), head = 8
            if n == 1 { n = big(i + 8, 8); head = 16 } else if n == 0 { n = r.upperBound - i }
            guard n >= head else { break }
            // The last of a file that was cut off is there as far as it goes.
            out.append((word(i + 4), min(i + head, r.upperBound)..<min(r.upperBound, n > r.upperBound - i ? r.upperBound : i + n)))
            guard n <= r.upperBound - i else { break }
            i += n
        }
        return out
    }
    private func word(_ i: Int) -> String { String(decoding: bytes(i..<i + 4), as: UTF8.self) }
    /// The words up to a zero.
    private func name(_ i: Int, _ end: Int) -> String { String(decoding: bytes(i..<max(i, end)).prefix { $0 != 0 }, as: UTF8.self) }

    func heic() {
        let top = boxes(0..<data.count)
        if let m = top.first(where: { $0.name == "moov" }), type == "public.heics" { film(m.r) }
        if frames.isEmpty, let m = top.first(where: { $0.name == "meta" }), m.r.count > 4 { items(m.r.lowerBound + 4..<m.r.upperBound) }
    }

    // MARK: Pictures that stand still

    private func items(_ r: Range<Int>) {
        let meta = Dictionary(boxes(r).map { ($0.name, $0.r) }) { a, _ in a }
        var all: [Int: Item] = [:], order: [Int] = [], ties: [(kind: String, from: Int, to: [Int])] = []
        if let r = meta["iinf"], r.count > 6 {
            for b in boxes(r.lowerBound + (at(r.lowerBound) == 0 ? 6 : 8)..<r.upperBound) where b.name == "infe" && at(b.r.lowerBound) >= 2 {
                let i = b.r.lowerBound, wide = at(i) > 2 ? 2 : 0, id = big(i + 4, 2 + wide)
                all[id, default: Item()].kind = word(i + 8 + wide)
                all[id]!.isHidden = at(i + 3) & 1 == 1
                order.append(id)
            }
        }
        if let r = meta["iloc"], r.count > 8 {
            let kind = at(r.lowerBound), sizes = big(r.lowerBound + 4, 2), wide = kind < 2 ? 2 : 4, inside = meta["idat"]?.lowerBound ?? 0
            var i = r.lowerBound + 6
            func next(_ n: Int) -> Int { defer { i += n }; return big(i, n) }
            for _ in 0..<next(wide) where i < r.upperBound {
                let id = next(wide), way = kind > 0 ? next(2) & 15 : 0
                i += 2
                let base = next(sizes >> 4 & 15) &+ (way == 1 ? inside : 0), many = next(2)
                for _ in 0..<many where i < r.upperBound {
                    if kind > 0 { i += sizes & 15 }
                    let from = base &+ next(sizes >> 12 & 15), n = next(sizes >> 8 & 15)
                    guard way < 2, from >= 0, from <= data.count else { continue }
                    all[id]?.places.append(from..<(n <= 0 || n > data.count - from ? data.count : from + n))
                }
            }
        }
        if let r = meta["iprp"] {
            let b = boxes(r), all_ = b.first { $0.name == "ipco" }.map { boxes($0.r) } ?? []
            for r in b.filter({ $0.name == "ipma" }).map(\.r) {
                let wide = at(r.lowerBound) == 0 ? 2 : 4, each = at(r.lowerBound + 3) & 1 == 1 ? 2 : 1
                var i = r.lowerBound + 8
                for _ in 0..<big(r.lowerBound + 4, 4) where i < r.upperBound {
                    let id = big(i, wide), n = at(i + wide)
                    i += wide + 1
                    for _ in 0..<n { let k = big(i, each) & (each == 2 ? 0x7FFF : 0x7F); i += each; if k > 0, k <= all_.count { all[id]?.says.append(all_[k - 1]) } }
                }
            }
        }
        if let r = meta["iref"], r.count > 4 {
            let wide = at(r.lowerBound) == 0 ? 2 : 4
            for b in boxes(r.lowerBound + 4..<r.upperBound) { let i = b.r.lowerBound; ties.append((b.name, big(i, wide), (0..<big(i + wide, 2)).filter { i + wide * ($0 + 1) + 2 < b.r.upperBound }.map { big(i + wide + 2 + wide * $0, wide) })) }
        }
        let first = meta["pitm"].map { big($0.lowerBound + 4, at($0.lowerBound) == 0 ? 2 : 4) } ?? order.first ?? 0
        /// What lies beside a picture: what is tied to it in this way.
        func beside(_ id: Int, _ kind: String) -> [Int] { ties.filter { $0.kind == kind && $0.to.contains(id) }.map(\.from) }
        func packs(_ tiles: [Int]) -> Packs? {
            guard let one = tiles.first, let c = all[one]?.says.first(where: { $0.name == "hvcC" }) else { return nil }
            let config = bytes(c.r)
            var out = Packs(config: config, places: [])
            for t in tiles {
                guard let i = all[t], i.kind == "hvc1", !i.places.isEmpty else { return nil }
                out.places.append(i.places)
            }
            return out
        }
        /// The picture that an item is, as it is packed.
        func packed(_ id: Int) -> Packed? {
            guard let i = all[id], let size = i.says.first(where: { $0.name == "ispe" })?.r else { return nil }
            var p = Packed(width: big(size.lowerBound + 4, 4), height: big(size.lowerBound + 8, 4), colors: Packs(config: [], places: []))
            let parts = ties.first { $0.kind == "dimg" && $0.from == id }?.to ?? []
            switch i.kind {
            case "hvc1": guard let c = packs([id]) else { return nil }; p.colors = c
            case "grid":
                guard let r = i.places.first, r.count >= 8, let c = packs(parts) else { return nil }
                let b = r.lowerBound, wide = at(b + 1) & 1 == 1 ? 4 : 2
                (p.width, p.height, p.columns, p.colors) = (big(b + 4, wide), big(b + 4 + wide, wide), at(b + 3) + 1, c)
                p.tile = parts.first.flatMap { all[$0]?.says.first { $0.name == "ispe" } }.map { (big($0.r.lowerBound + 4, 4), big($0.r.lowerBound + 8, 4)) } ?? (0, 0)
            default: return nil
            }
            return p
        }
        // What is only a part of another, or lies beside one, is none of the file's pictures. A brighter one that is made of two leaves the first as it is.
        let parts = Set(ties.filter { $0.kind == "dimg" && all[$0.from]?.kind != "tmap" }.flatMap(\.to)), apart = Set(ties.filter { ["auxl", "thmb"].contains($0.kind) }.map(\.from))
        var pictures: [[String: Any]] = []
        for id in order {
            guard let i = all[id], ["hvc1", "grid", "iden", "iovl", "av01"].contains(i.kind), !i.isHidden, !parts.contains(id), !apart.contains(id) else { continue }
            func said(_ n: String) -> Range<Int>? { i.says.first { $0.name == n }?.r }
            var f = Frame(width: 0, height: 0)
            if let r = said("ispe") { (f.width, f.height) = (big(r.lowerBound + 4, 4), big(r.lowerBound + 8, 4)) }
            f.packed = packed(id)
            if let r = said("pixi") { f.bits = at(r.lowerBound + 5); f.parts = at(r.lowerBound + 4) < 3 ? 1 : 3 } else if let c = f.packed?.colors.config, c.count > 18 { f.bits = Int(c[17] & 7) + 8; f.parts = c[16] & 3 == 0 ? 1 : 3 }
            for r in i.says where r.name == "colr" { colors(r.r, &f) }
            if let a = beside(id, "auxl").first(where: { a in all[a]?.says.contains { $0.name == "auxC" && ["urn:mpeg:hevc:2015:auxid:1", "urn:mpeg:mpegB:cicp:systems:auxiliary:alpha"].contains(name($0.r.lowerBound + 4, $0.r.upperBound)) } == true }) {
                f.isClear = true
                f.packed?.alpha = packed(a)?.colors
                f.packed?.isMultiplied = ties.contains { $0.kind == "prem" && $0.from == id && $0.to.contains(a) }
            }
            // Turned to the left by quarters, and mirrored, in the order in which they are said.
            var turned = CGAffineTransform.identity
            for s in i.says {
                if s.name == "irot" { for _ in 0..<(at(s.r.lowerBound) & 3) { turned = turned.concatenating(CGImage.upright(8)) } }
                if s.name == "imir" { turned = turned.concatenating(CGImage.upright(at(s.r.lowerBound) & 1 == 0 ? 4 : 2)) }
            }
            let way = (1...8).first { CGImage.upright($0) == turned } ?? 1
            f.says["{TIFF}"] = ["Orientation": way, "TileLength": f.packed.map { $0.columns == 1 ? f.height : $0.tile.height } ?? f.height, "TileWidth": f.packed.map { $0.columns == 1 ? f.width : $0.tile.width } ?? f.width]
            f.extra["Orientation"] = way
            if let r = said("clli") { f.extra["ContentLightLevelInfo"] = ["MaxContentLightLevel": big(r.lowerBound, 2), "MaxPicAverageLightLevel": big(r.lowerBound + 2, 2)] }
            if id == first { f.extra["PrimaryImage"] = 1; primary = frames.count }
            f.small = beside(id, "thmb").first.flatMap(packed)
            var told: [String: Any] = ["ImageIndex": frames.count, "Width": f.width, "Height": f.height, "Orientation": way, "ThumbnailImages": f.small.map { [["Width": $0.width, "Height": $0.height]] } ?? [] as [Any]]
            if let c = f.packed?.colors.config, c.count > 16, c[16] & 3 > 0 { told["ChromaSubsampling"] = ["4:2:0", "4:2:2", "4:4:4"][Int(c[16] & 3) - 1] }
            // "L008": a part alone, of eight bits
            if f.packed?.alpha != nil { told["AuxiliaryData"] = [["Width": f.width, "Height": f.height, "Orientation": way, "PixelFormat": 0x4C303038] as [String: Any]] }
            if f.parts == 3, let n = named?.name { told["NamedColorSpace"] = n }
            pictures.append(told)
            frames.append(f)
        }
        (extra["CanAnimate"], says["{FileContents}"]) = (0, ["ImageCount": frames.count, "Images": pictures])
        for id in beside(first, "cdsc") {
            guard let i = all[id], let r = i.places.first else { continue }
            if i.kind == "Exif", r.count > 4, case let n = big(r.lowerBound, 4) + 4, n < r.count { exif = bytes(r.lowerBound + n..<r.upperBound) }
            if i.kind == "mime" { xmp = i.places.flatMap { bytes($0) } }
        }
    }
    /// What a box says of colours: a profile, or numbers of H.273.
    private func colors(_ r: Range<Int>, _ f: inout Frame) {
        let i = r.lowerBound
        guard r.count > 4 else { return }
        switch word(i) {
        case "prof", "rICC": profile = bytes(i + 4..<r.upperBound); profileName = ICCProfile.name(profile!)
        case "nclx":
            let (p, t) = (big(i + 4, 2), big(i + 6, 2))
            f.packed?.matrix = big(i + 8, 2)
            f.packed?.isFull = at(i + 10) & 0x80 != 0
            guard profile == nil else { return }
            let n: CFString = switch (p, t) {
            case (9, 16): CGColorSpace.itur_2100_PQ
            case (9, 18): CGColorSpace.itur_2100_HLG
            case (9, _): CGColorSpace.itur_2020
            case (11, _), (12, 16), (12, 18): t == 16 ? CGColorSpace.displayP3_PQ : t == 18 ? CGColorSpace.displayP3_HLG : CGColorSpace.displayP3
            case (12, _): CGColorSpace.displayP3
            default: CGColorSpace.sRGB
            }
            named = CGColorSpace(name: n)
            profileName = named!.title
        default: break
        }
    }

    // MARK: Pictures that follow each other

    private func film(_ r: Range<Int>) {
        struct Track { var kind = "", width = 0, height = 0, packs = Packs(config: [], places: []), times: [Int] = [], scale = 1, shown: [Int] = [], colors: Range<Int>?, loops = 1 }
        var tracks: [Track] = [], whole = 1
        for b in boxes(r) {
            if b.name == "mvhd" { whole = max(1, at(b.r.lowerBound) == 1 ? big(b.r.lowerBound + 20, 4) : big(b.r.lowerBound + 12, 4)) }
            guard b.name == "trak" else { continue }
            var t = Track(), long = 0, piece = 0, repeats = false
            let track = boxes(b.r)
            if let h = track.first(where: { $0.name == "tkhd" })?.r.lowerBound { long = at(h) == 1 ? big(h + 28, 8) : big(h + 20, 4); if at(h) == 0, long == 0xFFFF_FFFF { long = .max } }
            if let e = track.first(where: { $0.name == "edts" }).flatMap({ boxes($0.r).first { $0.name == "elst" } })?.r.lowerBound { repeats = at(e + 3) & 1 == 1; piece = at(e) == 1 ? big(e + 8, 8) : big(e + 8, 4) }
            if repeats, piece > 0 { t.loops = long == .max || long < 0 ? 0 : max(1, Int((Double(long) / Double(piece)).rounded())) }
            guard let media = track.first(where: { $0.name == "mdia" }).map({ boxes($0.r) }) else { continue }
            for m in media {
                if m.name == "hdlr" { t.kind = word(m.r.lowerBound + 8) }
                if m.name == "mdhd" { t.scale = max(1, big(m.r.lowerBound + (at(m.r.lowerBound) == 1 ? 20 : 12), 4)) }
            }
            guard let table = media.first(where: { $0.name == "minf" }).flatMap({ boxes($0.r).first { $0.name == "stbl" } }).map({ Dictionary(boxes($0.r).map { ($0.name, $0.r.lowerBound) }) { a, _ in a } }) else { continue }
            guard let d = table["stsd"], let entry = boxes(d + 8..<d + 8 + big(d + 8, 4)).first, entry.name == "hvc1" || entry.name == "hev1" else { continue }
            (t.width, t.height) = (big(entry.r.lowerBound + 24, 2), big(entry.r.lowerBound + 26, 2))
            for e in boxes(min(entry.r.lowerBound + 78, entry.r.upperBound)..<entry.r.upperBound) { if e.name == "hvcC" { t.packs.config = bytes(e.r) }; if e.name == "colr" { t.colors = e.r } }
            // How long each is, which ones lie together, and where they begin.
            guard let z = table["stsz"], let c = table["stsc"], let o = table["stco"] ?? table["co64"] else { continue }
            let count = min(big(z + 8, 4), data.count), wide = table["stco"] == nil ? 8 : 4, runs = big(c + 4, 4)
            var n = 0, run = 0, chunk = 0
            while n < count, chunk < big(o + 4, 4) {
                while run + 1 < runs, big(c + 8 + 12 * (run + 1), 4) <= chunk + 1 { run += 1 }
                var from = big(o + 8 + wide * chunk, wide)
                for _ in 0..<big(c + 12 + 12 * run, 4) where n < count {
                    let size = big(z + 4, 4) == 0 ? big(z + 12 + 4 * n, 4) : big(z + 4, 4)
                    guard from >= 0, from <= data.count - size else { return }
                    t.packs.places.append([from..<from + size])
                    (from, n) = (from + size, n + 1)
                }
                chunk += 1
            }
            func counted(_ s: Int) -> [Int] { var out: [Int] = []; for k in 0..<min(big(s + 4, 4), count) { out += Array(repeating: big(s + 12 + 8 * k, 4), count: min(big(s + 8 + 8 * k, 4), count)) }; return out }
            t.times = table["stts"].map(counted) ?? []
            t.times += Array(repeating: 0, count: max(0, n - t.times.count))
            t.packs.starts = Array(repeating: table["stss"] == nil, count: n)
            if let s = table["stss"] { for k in 0..<min(big(s + 4, 4), n) { let i = big(s + 8 + 4 * k, 4) - 1; if i >= 0, i < n { t.packs.starts[i] = true } } }
            // They lie in the order in which one leans on another, which needn't be the one in which they are shown.
            t.shown = Array(0..<n)
            if let s = table["ctts"] {
                var late = counted(s).map { Int(Int32(truncatingIfNeeded: $0)) }, when = [Int](), now = 0
                late += Array(repeating: 0, count: max(0, n - late.count))
                for k in 0..<n { when.append(now + late[k]); now += t.times[k] }
                t.shown.sort { when[$0] < when[$1] }
            }
            tracks.append(t)
        }
        guard let t = tracks.first(where: { $0.kind != "auxv" }), !t.shown.isEmpty, t.packs.config.count > 18 else { return }
        let alpha = tracks.first { $0.kind == "auxv" && $0.packs.places.count == t.packs.places.count }
        var f = Frame(width: t.width, height: t.height)
        f.bits = Int(t.packs.config[17] & 7) + 8
        f.parts = t.packs.config[16] & 3 == 0 ? 1 : 3
        f.isClear = alpha != nil
        f.packed = Packed(width: t.width, height: t.height, colors: t.packs, alpha: alpha?.packs)
        // How far its numbers go is taken from themselves: Apple writes another thing here.
        if let c = t.colors { colors(c, &f); f.packed!.isFull = nil }
        let times = t.times.map { Double($0) / Double(t.scale) }
        func held(_ t: Double) -> Double { t < 0.05 ? 0.1 : t }
        frames = t.shown.enumerated().map { k, n in
            var g = f
            g.packed!.number = n
            g.seconds = times[k]
            g.says["{HEICS}"] = ["DelayTime": held(times[k]), "UnclampedDelayTime": times[k]]
            g.says["{TIFF}"] = k == 0 ? ["Orientation": 1, "TileLength": f.height, "TileWidth": f.width] : ["Orientation": 1]
            g.extra["Orientation"] = 1
            if k == 0 { g.extra["PrimaryImage"] = 1 }
            return g
        }
        says["{HEICS}"] = ["CanAnimate": 1, "CanvasPixelWidth": t.width, "CanvasPixelHeight": t.height, "LoopCount": t.loops, "FrameInfo": times.map { ["DelayTime": held($0)] }, "NamedColorSpace": named?.name ?? CGColorSpace.sRGB]
    }

    // MARK: Px

    /// A picture of it, whose px the painter makes once it is drawn.
    func photo(_ i: Int, times: Int) -> CGImage {
        let f = frames[i], p = f.packed
        // Tiles are made smaller each by itself, and have to be so many times something.
        var t = 1
        while t * 2 <= times, (p.map { $0.tile.width | $0.tile.height } ?? 0) % (t * 2) == 0 { t *= 2 }
        let g = CGImage(width: (f.width + t - 1) / t, height: (f.height + t - 1) / t, f.kind!) { [self] id, plain in
            guard let p else { unready("the px of a picture in a file of the kind \(type), unless they are packed as H.265 alone") }
            return film.withLock { Painter.keep(id, photo: asked(p, times: t, plain: plain)) }
        }
        g.from = type
        return g
    }
    /// What the painter is asked for one: its first tile or picture is the one that leans on no other. `plain` leaves its numbers as they are.
    private func asked(_ p: Packed, times: Int, plain: Bool) -> [UInt8] {
        var first = 0, last = p.colors.places.count - 1, file: UInt32 = 0, begins = false
        if let n = p.number {
            (file, last) = (filmNumber, n)
            // One that is further on in the file than the last one asks for no more than what is between them.
            first = (0...n).last { p.colors.starts[$0] } ?? 0
            if let was = shownLast, was < n, was >= first { first = was + 1 } else { begins = true }
            shownLast = n
        }
        var b = Painter.four(file) + Painter.four(UInt32(p.width)) + Painter.four(UInt32(p.height)) + Painter.four(UInt32(p.columns) + (begins ? 0x10000 : 0)) + Painter.four(UInt32(times))
        b += Painter.four(p.matrix.map { UInt32($0) } ?? .max) + Painter.four(p.isFull.map { $0 ? 1 : 0 } ?? .max) + Painter.four(p.isMultiplied ? 1 : 0)
        func add(_ part: [UInt8]) { b += Painter.four(UInt32(part.count)); b += part }
        for packs in [p.colors, p.alpha] {
            guard let packs else { b += Painter.four(0); continue }
            let to = min(last, packs.places.count - 1)
            b += Painter.four(UInt32(max(0, to - first + 1)))
            add(packs.config)
            for k in stride(from: first, through: to, by: 1) { add(packs.places[k].flatMap { bytes($0) }) }
        }
        let space = frames.first?.kind?.space
        add(plain || space == nil || space!.name == CGColorSpace.sRGB || space!.model != .rgb ? [] : space!.packed ?? { unready("the px of a HEIC picture in \(space!.name as String? ?? "a space without a name")") }())
        return b
    }
}
