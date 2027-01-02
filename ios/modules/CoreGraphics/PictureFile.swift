import Foundation

// What the file of a picture says of itself: which kind of file it is, how many pictures are in it, how the px of each lie, and the blocks that a
// camera or a program left in it. Only heads are read for that. The painter knows PNG, JPEG, GIF, WebP and BMP; the px of the others are made here.

@_spi(Modules) public final class PictureFile {
    public struct Frame {
        public var width: Int, height: Int
        /// How many bits a part has in the file, and how many parts there are of colour.
        public var bits = 8, parts = 3, isClear = false, seconds: Double?
        /// What the kind of file says of this one, by the names that ImageIO has for it.
        public var says: [String: [String: Any]] = [:]
        public var extra: [String: Any] = [:]
        /// Where it is, in a file that has several by themselves, and where its list of fields is in a TIFF.
        public var place: Range<Int>?, fields = 0
        /// The colours, each of three bytes, of one whose px are numbers of them.
        public var table: [UInt8]?
        var kind: PixelKind?
        /// How it is packed in a file of HEIC, and the small one beside it.
        var packed: Packed?, small: Packed?
    }
    public let data: Data
    public internal(set) var type = "", frames: [Frame] = []
    /// What holds for the whole file, by kind.
    public internal(set) var says: [String: [String: Any]] = [:], extra: [String: Any] = [:]
    public internal(set) var exif: [UInt8]?, xmp: [UInt8]?, iptc: [UInt8]?, profile: [UInt8]?
    public private(set) var dpi: (CGFloat, CGFloat)?
    /// Nothing but a guess was there for the colours when there is none of them: these files are taken to be in sRGB.
    public internal(set) var profileName: String?
    /// A space that has a name but no profile in the file.
    var named: CGColorSpace?
    /// Which of the pictures is the one that the file is known by.
    public internal(set) var primary = 0
    /// Under which number the painter keeps where it is in the film that this file has, and the picture that it was asked for last.
    lazy var filmNumber = Painter.nextImage()
    var shownLast: Int?
    let film = NSLock()

    // MARK: Bytes

    func at(_ i: Int) -> Int { i >= 0 && i < data.count ? Int(data[data.startIndex + i]) : 0 }
    func big(_ i: Int, _ n: Int) -> Int { var v = 0; for k in 0..<n { v = v << 8 | at(i + k) }; return v }
    private func little(_ i: Int, _ n: Int) -> Int { var v = 0; for k in 0..<n { v |= at(i + k) << (8 * k) }; return v }
    private func says(_ s: String, _ i: Int) -> Bool { let u = s.utf8; return i >= 0 && i + u.count <= data.count && data[(data.startIndex + i)..<(data.startIndex + i + u.count)].elementsEqual(u) }
    func bytes(_ r: Range<Int>) -> [UInt8] { let r = r.clamped(to: 0..<data.count); return [UInt8](data[(data.startIndex + r.lowerBound)..<(data.startIndex + r.upperBound)]) }

    /// The kind of file by its first bytes.
    public static func type(of d: Data) -> String? {
        let b = [UInt8](d.prefix(18))
        func says(_ s: String, _ i: Int = 0) -> Bool { let u = Array(s.utf8); return b.count >= i + u.count && Array(b[i..<i + u.count]) == u }
        if b.starts(with: [0x89, 0x50, 0x4E, 0x47]) { return "public.png" }
        if b.starts(with: [0xFF, 0xD8, 0xFF]) { return "public.jpeg" }
        if says("GIF8"), b.count > 12 { return "com.compuserve.gif" }
        if says("RIFF"), says("WEBP", 8) { return "org.webmproject.webp" }
        if says("ftyp", 4) {
            if says("avi", 8) { return "public.avif" }
            return says("hevc", 8) || says("hevx", 8) || says("msf1", 8) ? "public.heics" : says("heic", 8) || says("heix", 8) ? "public.heic" : says("mif1", 8) ? "public.heif" : nil
        }
        if b.starts(with: [0x49, 0x49, 0x2A, 0]) || b.starts(with: [0x4D, 0x4D, 0, 0x2A]) { return "public.tiff" }
        if says("BM") { return "com.microsoft.bmp" }
        if b.starts(with: [0, 0, 1, 0]), b.count > 6, b[4] > 0 { return "com.microsoft.ico" }
        if says("icns") { return "com.apple.icns" }
        if b.starts(with: [0, 0, 0, 12, 0x6A, 0x50]) || b.starts(with: [0xFF, 0x4F, 0xFF, 0x51]) { return "public.jpeg-2000" }
        if b.count > 2, b[0] == 0x50, b[1] >= 0x31, b[1] <= 0x36, b[2] <= 32 { return "public.pbm" }
        if says("8BPS") { return "com.adobe.photoshop-image" }
        if says("#?RADIANCE") || says("#?RGBE") { return "public.radiance" }
        if b.starts(with: [0x76, 0x2F, 0x31, 1]) { return "com.ilm.openexr-image" }
        // This one begins with nothing of its own.
        if b.count == 18, b[1] < 2, [1, 2, 3, 9, 10, 11].contains(b[2]), [8, 15, 16, 24, 32].contains(b[16]), b[12] | b[13] > 0, b[14] | b[15] > 0, b[17] & 0xC0 == 0 { return "com.truevision.tga-image" }
        return nil
    }
    public static func isPacked(_ type: String) -> Bool { type.hasPrefix("public.hei") || type == "public.avif" }
    public init?(_ d: Data) {
        guard let t = Self.type(of: d) else { return nil }
        (data, type) = (d, t)
        switch t {
        case "public.png": png()
        case "public.jpeg": jpeg()
        case "com.compuserve.gif": gif()
        case "org.webmproject.webp": webp()
        case "com.microsoft.bmp": bmp()
        case "public.tiff": tiff()
        case "com.microsoft.ico": ico()
        case "com.apple.icns": icns()
        case "com.truevision.tga-image": tga()
        case "public.pbm": pbm()
        case "public.heic", "public.heics", "public.heif", "public.avif": heic()
        default: unready("pictures in files of the kind \(t)")
        }
        for i in frames.indices where frames[i].kind == nil { frames[i].kind = usual(frames[i]) }
    }
    /// The space that the numbers of its px are in.
    private lazy var space: (CGColorSpace, CGColorSpace, CGColorSpace) = {
        let usual = (CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!, CGColorSpace(name: CGColorSpace.sRGB)!, CGColorSpace(name: CGColorSpace.genericCMYK)!)
        if let named, profile == nil { return (usual.0, named, usual.2) }
        guard let profile, let s = CGColorSpace(iccData: Data(profile) as CFData) else { return usual }
        let known = [CGColorSpace.sRGB, CGColorSpace.displayP3, CGColorSpace.adobeRGB1998, CGColorSpace.genericGrayGamma2_2, CGColorSpace.genericCMYK].map { CGColorSpace(name: $0)! }.first { $0.title == profileName } ?? s
        return s.numberOfComponents == 1 ? (known, usual.1, usual.2) : s.numberOfComponents == 4 ? (usual.0, usual.1, known) : (usual.0, known, usual.2)
    }()
    private func usual(_ f: Frame) -> PixelKind {
        func kind(_ bits: Int, _ each: Int, _ a: CGImageAlphaInfo, _ s: CGColorSpace, _ more: UInt32 = 0) -> PixelKind { PixelKind(bits: bits, each: each, info: CGBitmapInfo(rawValue: a.rawValue | more), space: s) }
        let (gray, rgb, cmyk) = space, deep = f.bits == 16
        if let t = f.table, !f.isClear { return PixelKind(bits: 8, each: 8, info: [], space: t.withUnsafeBufferPointer { CGColorSpace(indexedBaseSpace: rgb, last: t.count / 3 - 1, colorTable: $0.baseAddress!) }) }
        // PNG alone is multiplied by its opacity while it is read, and not when it is gray.
        let a: CGImageAlphaInfo = f.isClear ? type == "public.png" && !deep && f.parts == 3 ? .premultipliedLast : .last : .noneSkipLast
        return switch f.parts {
        case 1: f.isClear ? kind(deep ? 16 : 8, deep ? 32 : 16, .last, gray, deep ? 0x1000 : 0) : kind(deep ? 16 : 8, deep ? 16 : 8, .none, gray, deep ? 0x1000 : 0)
        case 4: kind(deep ? 16 : 8, deep ? 64 : 32, .none, cmyk, deep ? 0x1000 : 0)
        case 3 where deep && !f.isClear: kind(16, 48, .none, rgb, 0x1000)
        default: kind(deep ? 16 : 8, deep ? 64 : 32, a, rgb, deep ? 0x1000 : type == "com.microsoft.bmp" ? 0x4000 : 0)
        }
    }

    /// What its px are if none of them lets anything through, for a PNG that has an opacity for each.
    var ifOpaque: PixelKind? { guard type == "public.png", var f = frames.first, frames.count == 1, f.isClear, f.bits == 8, f.table == nil else { return nil }; f.isClear = false; return usual(f) }
    /// Whether something shows through one of its pictures. Of a PNG only its px tell.
    @_spi(Modules) public func isClear(_ at: Int) -> Bool { frames[at].isClear && (ifOpaque == nil || CGImage(file: data).map { !Painter.isOpaque($0) } ?? true) }

    // MARK: The kinds of file

    private func png() {
        var i = 8, f = Frame(width: big(16, 4), height: big(20, 4)), own: [String: Any] = ["InterlaceType": at(28)], times: [Double] = [], loops: Int?, names: [String: Any] = [:]
        let kind = at(25)
        (f.bits, f.parts, f.isClear) = (at(24), kind == 0 || kind == 4 ? 1 : 3, kind >= 4)
        while i + 8 <= data.count {
            let n = big(i, 4), from = i + 8, to = from + n
            guard n >= 0 else { break }
            if says("PLTE", i + 4), kind == 3 { f.table = bytes(from..<to); profileName = profileName ?? "sRGB IEC61966-2.1" }
            else if says("tRNS", i + 4) { f.isClear = true }
            else if says("eXIf", i + 4) { exif = bytes(from..<to) }
            else if says("iCCP", i + 4) { let b = bytes(from..<to); if let end = b.firstIndex(of: 0), end + 2 < b.count { profile = PDFFilters.flate(Array(b[(end + 2)...])); profileName = ICCProfile.name(profile!) ?? String(decoding: b[..<end], as: UTF8.self) } }
            else if says("sRGB", i + 4) { profileName = "sRGB IEC61966-2.1"; own["sRGBIntent"] = at(from); own["Gamma"] = own["Gamma"] ?? 0.45455; own["Chromaticities"] = own["Chromaticities"] ?? [0.3127, 0.329, 0.64, 0.33, 0.3, 0.6000000000000001, 0.15, 0.06] }
            else if says("gAMA", i + 4) { own["Gamma"] = Double(big(from, 4)) / 100_000 }
            else if says("cHRM", i + 4) { own["Chromaticities"] = (0..<8).map { Double(big(from + 4 * $0, 4)) / 100_000 } }
            else if says("pHYs", i + 4) { let (x, y) = (big(from, 4), big(from + 4, 4)); (own["XPixelsPerMeter"], own["YPixelsPerMeter"]) = (x, y); if at(from + 8) == 1 { dpi = ((CGFloat(x) * 0.0254).rounded(), (CGFloat(y) * 0.0254).rounded()) } }
            else if says("acTL", i + 4) { loops = big(from + 4, 4) }
            else if says("fcTL", i + 4) { let d = big(from + 22, 2); times.append(Double(big(from + 20, 2)) / Double(d == 0 ? 100 : d)) }
            else if says("tEXt", i + 4) || says("iTXt", i + 4) {
                let b = bytes(from..<to)
                if let end = b.firstIndex(of: 0) {
                    let k = String(decoding: b[..<end], as: UTF8.self)
                    var rest = Array(b[(end + 1)...])
                    if says("iTXt", i + 4), rest.count > 2 {
                        let packed = rest[0] == 1
                        rest = Array(rest[2...])
                        for _ in 0..<2 { if let z = rest.firstIndex(of: 0) { rest = Array(rest[(z + 1)...]) } }
                        if packed { rest = PDFFilters.flate(rest) }
                    }
                    if k == "XML:com.adobe.xmp" { xmp = rest } else { names[k.filter { $0 != " " }] = String(decoding: rest, as: UTF8.self) }
                }
            }
            else if says("IEND", i + 4) { break }
            i = to + 4
        }
        own.merge(names) { a, _ in a }
        if let loops, !times.isEmpty {
            // One that says it stands for next to no time stands for a while.
            let held = times.map { $0 < 0.011 ? 0.05 : Double(Float($0)) }
            says["{PNG}"] = ["CanvasPixelWidth": f.width, "CanvasPixelHeight": f.height, "LoopCount": loops, "FrameInfo": times.map { ["DelayTime": $0 < 0.011 ? 0.05 : $0] }]
            frames = zip(times, held).map { t, h in var g = f; g.seconds = t; g.says["{PNG}"] = own.merging(["DelayTime": h, "UnclampedDelayTime": t]) { $1 }; return g }
        } else { f.says["{PNG}"] = own; frames = [f] }
    }
    private func jpeg() {
        var i = 2, f: Frame?, parts: [(Int, [UInt8])] = [], jfif: [String: Any]?
        while i + 4 <= data.count {
            guard at(i) == 0xFF else { i += 1; continue }
            let m = at(i + 1)
            if m == 0xFF { i += 1; continue }
            if m == 0xD8 || m >= 0xD0 && m <= 0xD7 || m == 1 { i += 2; continue }
            if m == 0xDA || m == 0xD9 { break }
            let n = big(i + 2, 2), from = i + 4, to = i + 2 + n
            switch m {
            case 0xC0...0xC3, 0xC5...0xC7, 0xC9...0xCB, 0xCD...0xCF:
                f = Frame(width: big(from + 3, 2), height: big(from + 1, 2))
                (f!.bits, f!.parts) = (at(from), at(from + 5))
                if m == 0xC2 { jfif?["IsProgressive"] = true }
            case 0xE0 where says("JFIF\0", from):
                let unit = at(from + 7), x = big(from + 8, 2), y = big(from + 10, 2)
                jfif = ["JFIFVersion": [at(from + 5), at(from + 6) / 16, at(from + 6) % 16], "DensityUnit": unit, "XDensity": x, "YDensity": y]
                if unit > 0 { dpi = unit == 1 ? (CGFloat(x), CGFloat(y)) : ((CGFloat(x) * 2.54).rounded(), (CGFloat(y) * 2.54).rounded()) }
            case 0xE1 where says("Exif\0", from): exif = exif ?? bytes(from + 6..<to)
            case 0xE1 where says("http://ns.adobe.com/xap/1.0/\0", from): xmp = xmp ?? bytes(from + 29..<to)
            case 0xE2 where says("ICC_PROFILE\0", from): parts.append((at(from + 12), bytes(from + 14..<to)))
            case 0xED where says("Photoshop 3.0\0", from):
                // Blocks with a number and a name each: the one of news agencies is 1028.
                var k = from + 14
                while k + 12 <= to, says("8BIM", k) { let id = big(k + 4, 2), name = (at(k + 6) + 2) / 2 * 2, size = big(k + 6 + name, 4), here = k + 10 + name; if id == 1028, size > 0 { iptc = bytes(here..<min(to, here + size)) }; k = here + (size + 1) / 2 * 2 }
            default: break
            }
            i = max(to, i + 2)
        }
        guard var f, f.width > 0 else { return }
        if !parts.isEmpty { profile = parts.sorted { $0.0 < $1.0 }.flatMap(\.1); profileName = ICCProfile.name(profile!) }
        if profileName == nil { profileName = f.parts == 1 ? "Generic Gray Gamma 2.2 Profile" : f.parts == 4 ? "Generic CMYK Profile" : "sRGB IEC61966-2.1" }
        if let jfif { f.says["{JFIF}"] = jfif }
        frames = [f]
    }
    private func gif() {
        let w = little(6, 2), h = little(8, 2), flags = at(10), shared = flags & 0x80 != 0
        var i = 13 + (shared ? 3 << (flags & 7 + 1) : 0), clear = false, time = 0.0, said = false, loops = 1, f = Frame(width: w, height: h)
        profileName = "sRGB IEC61966-2.1"
        func skip(_ from: Int) -> Int { var k = from; while k < data.count, at(k) > 0 { k += 1 + at(k) }; return k + 1 }
        while i < data.count {
            if at(i) == 0x21 {
                if at(i + 1) == 0xF9 { said = true; clear = at(i + 3) & 1 == 1; time = Double(little(i + 4, 2)) / 100 }
                if at(i + 1) == 0xFF, says("NETSCAPE2.0", i + 3), at(i + 15) == 1 { let n = little(i + 16, 2); loops = n == 0 ? 0 : n + 1 }
                i = skip(i + 2)
            } else if at(i) == 0x2C {
                // What lies around a smaller one is clear too when it is the first.
                f.isClear = clear || frames.isEmpty && (little(i + 5, 2) < w || little(i + 7, 2) < h)
                f.seconds = time
                let held = time < 0.011 ? 0.1 : time
                // One that says nothing of how it is shown has nothing of this to say either.
                f.says["{GIF}"] = said ? ["DelayTime": held, "UnclampedDelayTime": time] : nil
                frames.append(f)
                (clear, time, said) = (false, 0, false)
                let own = at(i + 9)
                i = skip(i + 10 + (own & 0x80 != 0 ? 3 << (own & 7 + 1) : 0) + 1)
            } else { break }
        }
        says["{GIF}"] = ["CanvasPixelWidth": w, "CanvasPixelHeight": h, "HasGlobalColorMap": shared, "LoopCount": loops, "FrameInfo": frames.map { ["DelayTime": $0.seconds! < 0.011 ? 0.1 : $0.seconds!, "UnclampedDelayTime": $0.seconds!] }]
    }
    private func webp() {
        var i = 12, size: (Int, Int)?, clear = false, loops = 1, times: [Double] = [], moves = false
        func still(_ k: Int) {
            if says("VP8 ", k) { if size == nil { size = (little(k + 14, 2) & 0x3FFF, little(k + 16, 2) & 0x3FFF) } }
            else if says("VP8L", k) { let v = little(k + 9, 4); if size == nil { size = (v & 0x3FFF + 1, v >> 14 & 0x3FFF + 1) }; clear = clear || v >> 28 & 1 == 1 }
            else if says("ALPH", k) { clear = true }
        }
        while i + 8 <= data.count {
            let n = little(i + 4, 4), from = i + 8
            if says("VP8X", i) { size = (little(from + 4, 3) + 1, little(from + 7, 3) + 1); clear = at(from) & 0x10 != 0; moves = at(from) & 2 != 0 }
            else if says("ANIM", i) { loops = little(from + 4, 2) }
            else if says("ANMF", i) { times.append(Double(little(from + 12, 3)) / 1000) }
            else if says("ICCP", i) { profile = bytes(from..<from + n); profileName = ICCProfile.name(profile!) }
            else if says("EXIF", i) { var b = bytes(from..<from + n); if b.starts(with: Array("Exif\0\0".utf8)) { b = Array(b.dropFirst(6)) }; exif = b }
            else if says("XMP ", i) { xmp = bytes(from..<from + n) }
            else { still(i) }
            i = from + (n + 1) / 2 * 2
        }
        guard let size else { return }
        var f = Frame(width: size.0, height: size.1)
        f.isClear = clear
        func held(_ t: Double) -> Double { t < 0.011 ? 0.1 : t }
        if moves, !times.isEmpty { frames = times.map { var g = f; g.seconds = $0; g.says["{WebP}"] = ["DelayTime": held($0), "UnclampedDelayTime": $0]; return g } } else { times = [0]; frames = [f] }
        says["{WebP}"] = ["CanvasPixelWidth": size.0, "CanvasPixelHeight": size.1, "LoopCount": loops, "FrameInfo": times.map { ["DelayTime": held($0), "UnclampedDelayTime": $0] }]
    }
    private func bmp() {
        let head = little(14, 4), old = head == 12, bits = little(old ? 24 : 28, 2), high = old ? little(20, 2) : Int(Int32(truncatingIfNeeded: little(22, 4)))
        var f = Frame(width: little(18, old ? 2 : 4), height: abs(high))
        if bits <= 8 {
            let n = old ? 1 << bits : little(46, 4) == 0 ? 1 << bits : min(256, little(46, 4)), from = 14 + head, each = old ? 3 : 4
            f.table = (0..<n).flatMap { [UInt8(at(from + each * $0 + 2)), UInt8(at(from + each * $0 + 1)), UInt8(at(from + each * $0))] }
            profileName = "sRGB IEC61966-2.1"
        }
        f.isClear = bits == 32 && head >= 56 && little(66, 4) != 0
        if !old, little(38, 4) > 0 { dpi = ((CGFloat(little(38, 4)) * 0.0254).rounded(), (CGFloat(little(42, 4)) * 0.0254).rounded()) }
        frames = [f]
    }
    private func ico() {
        for k in 0..<little(4, 2) {
            let e = 6 + 16 * k, n = little(e + 8, 4), from = little(e + 12, 4), r = from..<from + n
            guard n > 0, from + n <= data.count else { continue }
            let sub = data[(data.startIndex + from)..<(data.startIndex + from + n)]
            if Self.type(of: sub) == "public.png", let p = PictureFile(sub), var f = p.frames.first { f.place = r; f.extra["type"] = "public.png"; frames.append(f) }
            else {
                var f = Frame(width: little(from + 4, 4), height: little(from + 8, 4) / 2)
                (f.isClear, f.place) = (true, r)
                frames.append(f)
            }
        }
        // The largest is the one that is shown.
        frames.sort { $0.width > $1.width }
    }
    private func icns() {
        // The newest look of each size first.
        let order: [String: (Int, Int)] = ["ic10": (0, 144), "ic14": (1, 144), "ic09": (2, 72), "ic13": (3, 144), "ic08": (4, 72), "ic07": (5, 72), "ic12": (6, 144), "icp6": (7, 72), "ic11": (8, 144), "icp5": (9, 72), "icp4": (10, 72)]
        var i = 8, all: [(Int, Frame, [String: Any])] = []
        while i + 8 <= min(data.count, big(4, 4)) {
            let n = big(i + 4, 4), name = String(decoding: bytes(i..<i + 4), as: UTF8.self), sub = data[(data.startIndex + i + 8)..<(data.startIndex + max(i + 8, min(data.count, i + n)))]
            if let (at, dpi) = order[name], Self.type(of: sub) == "public.png", let p = PictureFile(sub), var f = p.frames.first {
                f.place = i + 8..<i + n
                f.extra = ["type": "public.png", "kCGImagePropertyICNSIndexSelector": name, "DPIWidth": CGFloat(dpi), "DPIHeight": CGFloat(dpi)]
                all.append((at, f, ["DPIHeight": dpi, "DPIWidth": dpi, "IconType": name, "PixelHeight": f.height, "PixelWidth": f.width]))
            }
            guard n >= 8 else { break }
            i += n
        }
        all.sort { $0.0 < $1.0 }
        frames = all.map(\.1)
        says["{FileContents}"] = ["ImageCount": all.count, "Images": all.map(\.2)]
    }
    private func tga() {
        var f = Frame(width: little(12, 2), height: little(14, 2))
        let kind = at(2) & 7
        f.parts = kind == 3 ? 1 : 3
        f.isClear = at(17) & 15 > 0 && kind != 3 && (kind == 1 ? at(7) : at(16)) >= 32
        f.says["{TGA}"] = ["Compression": at(2) >= 9 ? 1 : 0]
        frames = [f]
    }
    /// The words at the head, each after some white and notes: how wide, how high and, but for black and white, the largest number.
    private func words() -> (all: [Int], end: Int) {
        var i = 2, all: [Int] = []
        let many = at(1) == 0x31 || at(1) == 0x34 ? 2 : 3
        while all.count < many, i < data.count {
            if at(i) == 0x23 { while i < data.count, at(i) != 10 { i += 1 } } else if at(i) <= 32 { i += 1 } else { var v = 0; while at(i) >= 48, at(i) <= 57, v < 1 << 24 { v = v * 10 + at(i) - 48; i += 1 }; all.append(v); if at(i) > 32 { break } }
        }
        return (all + [1, 1, 1], i + 1)
    }
    private func pbm() {
        let w = words().all
        var f = Frame(width: w[0], height: w[1])
        f.parts = [0x33, 0x36].contains(at(1)) ? 3 : 1
        profileName = f.parts == 1 ? "Generic Gray Gamma 2.2 Profile" : "sRGB IEC61966-2.1"
        frames = [f]
    }

    // MARK: TIFF

    /// Each field of a list: its kind, how many there are and where they are.
    private func list(_ from: Int) -> (fields: [Int: (kind: Int, count: Int, at: Int)], next: Int) {
        let n = word(from, 2)
        var out: [Int: (kind: Int, count: Int, at: Int)] = [:]
        for k in 0..<n {
            let e = from + 2 + 12 * k, kind = word(e + 2, 2), count = word(e + 4, 4), each = [0, 1, 1, 2, 4, 8, 1, 1, 2, 4, 8, 4, 8][min(12, kind)]
            guard e + 12 <= data.count else { break }
            out[word(e, 2)] = (kind, count, each * count > 4 ? word(e + 8, 4) : e + 8)
        }
        return (out, word(from + 2 + 12 * n, 4))
    }
    private func word(_ i: Int, _ n: Int) -> Int { at(0) == 0x49 ? little(i, n) : big(i, n) }
    private func numbers(_ f: (kind: Int, count: Int, at: Int)?) -> [Int] { f.map { f in let n = f.kind == 3 ? 2 : f.kind == 4 ? 4 : 1; return (0..<min(f.count, data.count / n)).map { word(f.at + n * $0, n) } } ?? [] }
    private func tiff() {
        var next = word(4, 4), seen: Set<Int> = []
        while next > 0, next < data.count, seen.insert(next).inserted {
            let (l, n) = list(next)
            func one(_ t: Int, _ usual: Int) -> Int { numbers(l[t]).first ?? usual }
            var f = Frame(width: one(256, 0), height: one(257, 0))
            let look = one(262, 1), samples = one(277, 1), base = look == 2 || look == 6 ? 3 : look == 5 ? 4 : 1
            (f.bits, f.parts, f.fields) = (max(8, one(258, 1)), base, next)
            f.isClear = samples > base && look != 3
            if look == 3 { let t = numbers(l[320]), n = t.count / 3; f.table = (0..<n).flatMap { [UInt8(t[$0] >> 8), UInt8(t[n + $0] >> 8), UInt8(t[2 * n + $0] >> 8)] } }
            if frames.isEmpty, let p = l[34675] { profile = bytes(p.at..<p.at + p.count); profileName = ICCProfile.name(profile!) }
            if frames.isEmpty, let p = l[700] { xmp = bytes(p.at..<p.at + p.count) }
            if frames.isEmpty, let p = l[33723] { iptc = bytes(p.at..<p.at + p.count * (p.kind == 4 ? 4 : 1)) }
            guard f.width > 0, f.height > 0, one(254, 0) & 1 == 0 || frames.isEmpty else { next = n; continue }
            f.kind = usual(f)
            // Already multiplied, as it says.
            let times = f.isClear && numbers(l[338]).first == 1, halves = one(339, 1) == 3 && f.bits == 16 && f.parts == 3
            if times || halves, f.parts == 3, let k = f.kind { f.kind = PixelKind(bits: f.bits, each: k.each, info: CGBitmapInfo(rawValue: (!f.isClear ? .none : times ? CGImageAlphaInfo.premultipliedLast : .last).rawValue | (f.bits == 16 ? halves ? 0x1100 : 0x1000 : 0)), space: halves && k.space?.name == CGColorSpace.sRGB ? CGColorSpace(name: CGColorSpace.extendedSRGB) : k.space) }
            frames.append(f)
            next = n
        }
        exif = nil
    }
    private func tiffPixels(_ f: Frame) -> Data {
        let (l, _) = list(f.fields)
        func one(_ t: Int, _ usual: Int) -> Int { numbers(l[t]).first ?? usual }
        let bits = one(258, 1), samples = one(277, 1), look = one(262, 1), pack = one(259, 1), tiled = l[322] != nil, backwards = one(266, 1) == 2
        guard one(284, 1) == 1 || samples == 1 else { unready("a TIFF whose parts lie apart") }
        guard [1, 2, 4, 8, 16].contains(bits), one(339, 1) == 1 || bits == 16 && f.parts == 3 else { unready("a TIFF with \(bits) bits a part") }
        let w = tiled ? one(322, 1) : f.width, h = tiled ? one(323, 1) : min(f.height, one(278, f.height)), from = numbers(l[tiled ? 324 : 273]), sizes = numbers(l[tiled ? 325 : 279])
        let across = tiled ? (f.width + w - 1) / w : 1, row = (w * samples * bits + 7) / 8, each = bits == 16 ? 2 : 1, out = f.kind!.each / 8
        var all = Data(count: f.width * f.height * out)
        let tables = l[347].map { bytes($0.at..<$0.at + $0.count) }
        all.withUnsafeMutableBytes { (to: UnsafeMutableRawBufferPointer) in
            for (i, start) in from.enumerated() {
                let left = i % across * w, top = i / across * h, high = min(h, f.height - top)
                guard high > 0 else { break }
                var b = bytes(start..<start + (i < sizes.count ? sizes[i] : data.count))
                if backwards { b = b.map { v in var r: UInt8 = 0; for k in 0..<8 where v >> k & 1 == 1 { r |= 0x80 >> k }; return r } }
                switch pack {
                case 1: break
                case 2, 3, 4:
                    var x = Fax(b)
                    (x.kind, x.columns, x.rows, x.aligned, x.blackIsOne) = (pack == 4 ? -1 : pack == 3 && one(292, 0) & 1 == 1 ? 1 : 0, w, high, pack == 2, true)
                    b = x.rows()
                case 5: b = PDFFilters.lzw(b, early: 1)
                case 8, 32946: b = PDFFilters.flate(b)
                case 32773: b = PDFFilters.runs(b)
                case 7:
                    // Tables that all of them share are in a file without a picture.
                    if let tables, tables.count > 4 { b = Array(tables.dropLast(2)) + Array(b.dropFirst(2)) }
                    guard let p = CGImage(file: Data(b))?.pixels else { continue }
                    for y in 0..<high { for x in 0..<min(w, f.width - left) { let o = ((top + y) * f.width + left + x) * out, k = 4 * (y * w + x); if k + 3 < p.count { for c in 0..<min(out, 4) { to[o + c] = p[k + c] } } } }
                    continue
                default: unready("a TIFF packed in the way \(pack)")
                }
                if one(317, 1) == 2 { guard bits == 8 else { unready("the differences of a TIFF with \(bits) bits a part") }; for y in 0..<min(high, b.count / max(1, row)) { for x in samples..<max(samples, row) { b[y * row + x] = b[y * row + x] &+ b[y * row + x - samples] } } }
                for y in 0..<high { for x in 0..<min(w, f.width - left) {
                    let o = ((top + y) * f.width + left + x) * out
                    for c in 0..<min(samples, max(1, out / each)) {
                        var v: Int
                        if bits < 8 { let bit = (x * samples + c) * bits, k = y * row + bit / 8; v = k < b.count ? Int(b[k]) >> (8 - bits - bit % 8) & (1 << bits - 1) : 0; if look != 3 { v = v * 255 / (1 << bits - 1) } }
                        else { let k = y * row + (x * samples + c) * each; guard k + each <= b.count else { continue }; v = each == 1 ? Int(b[k]) : at(0) == 0x49 ? Int(b[k]) | Int(b[k + 1]) << 8 : Int(b[k]) << 8 | Int(b[k + 1]) }
                        if look == 0 { v = (bits == 16 ? 65535 : 255) - v }
                        if each == 1 { to[o + c] = UInt8(v) } else { (to[o + 2 * c], to[o + 2 * c + 1]) = (UInt8(v & 255), UInt8(v >> 8)) }
                    }
                    if samples == 3, out / each == 4 { for k in 0..<each { to[o + 3 * each + k] = 255 } }
                } }
            }
        }
        return all
    }

    // MARK: Px

    /// A picture of it, which is made when it is drawn. `times` shorter on each side, if the painter reads it.
    public func image(_ i: Int, times: Int = 1) -> CGImage? {
        guard frames.indices.contains(i), frames[i].width > 0, frames[i].height > 0 else { return nil }
        let f = frames[i], row = f.width * f.kind!.each / 8
        if Self.isPacked(type) { return photo(i, times: times) }
        if let p = f.place, f.extra["type"] != nil { let g = CGImage(file: data[(data.startIndex + p.lowerBound)..<(data.startIndex + p.upperBound)], times: times); g?.from = "public.png"; return g }
        guard let p = pixels(i) else {
            if frames.count > 1, all == nil { all = Painter.frames(data).map(\.image) }
            let g = frames.count == 1 ? CGImage(file: data, times: times) : i < all!.count ? all![i] : nil
            // Of one that may be opaque its px tell, once somebody asks.
            if let g { if ifOpaque == nil { g.lies(f.kind!, row: (g.width * f.kind!.each + 7) / 8) }; g.from = type }
            return g
        }
        let g = CGImage(width: f.width, height: f.height, bitsPerComponent: f.kind!.bits, bitsPerPixel: f.kind!.each, bytesPerRow: row, space: f.kind!.space!, bitmapInfo: f.kind!.info, provider: p, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        g?.from = type
        return g
    }
    private var all: [CGImage]?
    /// The px of a kind of file that the painter doesn't read, each time that they are asked for.
    func pixels(_ i: Int) -> CGDataProvider? {
        let f = frames[i]
        return switch type {
        case "public.tiff": CGDataProvider { [self] in tiffPixels(f) }
        case "public.pbm": CGDataProvider { [self] in pbmPixels(f) }
        case "com.truevision.tga-image": CGDataProvider { [self] in tgaPixels(f) }
        case "com.microsoft.ico", "com.apple.icns": f.extra["type"] == nil ? CGDataProvider { [self] in iconPixels(f) } : CGDataProvider { [self] in image(i)!.dataProvider!.data! as Data }
        default: nil
        }
    }
    /// The file without what it says of its colours, for the numbers as they are: the painter makes them into sRGB.
    func unsaid() -> Data? {
        guard ["public.png", "public.jpeg"].contains(type), let k = frames.first?.kind, k.bits == 8, k.space?.model == .rgb, k.space?.name != CGColorSpace.sRGB else { return nil }
        var out = Data(), i = type == "public.png" ? 8 : 2
        func part(_ r: Range<Int>) -> Data { data[(data.startIndex + r.lowerBound)..<(data.startIndex + min(data.count, r.upperBound))] }
        out += part(0..<i)
        if type == "public.png" { while i + 12 <= data.count { let n = big(i, 4) + 12; if !["iCCP", "cICP", "gAMA", "cHRM"].contains(where: { says($0, i + 4) }) { out += part(i..<i + n) }; i += n } }
        else {
            while i + 4 <= data.count, at(i) == 0xFF, at(i + 1) != 0xDA { let n = at(i + 1) == 0xFF ? 1 : big(i + 2, 2) + 2; if at(i + 1) != 0xE2 || !says("ICC_PROFILE\0", i + 4) { out += part(i..<i + n) }; i += n }
            out += part(i..<data.count)
        }
        return out
    }
    /// The px of a PNG with 16 bits for each part, as it has them: the painter knows 8.
    func deepPixels() -> Data? {
        guard type == "public.png", at(24) == 16, let f = frames.first, let k = f.kind, k.bits == 16 else { return nil }
        var i = 8, b: [UInt8] = []
        while i + 12 <= data.count { let n = big(i, 4); if says("IDAT", i + 4) { b += bytes(i + 8..<i + 8 + n) }; i += 12 + n }
        b = PDFFilters.flate(b)
        let parts = [0: 1, 2: 3, 4: 2, 6: 4][at(25)]!, each = parts * 2, out = k.each / 8
        var all = Data(count: f.width * f.height * out), from = 0
        let ways = at(28) == 1 ? [(0, 0, 8, 8), (4, 0, 8, 8), (0, 4, 4, 8), (2, 0, 4, 4), (0, 2, 2, 4), (1, 0, 2, 2), (0, 1, 1, 2)] : [(0, 0, 1, 1)]
        all.withUnsafeMutableBytes { (to: UnsafeMutableRawBufferPointer) in
            for (x0, y0, dx, dy) in ways where x0 < f.width && y0 < f.height {
                let n = (f.width - x0 + dx - 1) / dx, row = n * each
                var was = [UInt8](repeating: 0, count: row)
                for y in stride(from: y0, to: f.height, by: dy) {
                    guard from + row < b.count else { return }
                    let way = b[from]
                    for x in 0..<row {
                        let left = x < each ? 0 : Int(b[from + 1 + x - each]), up = Int(was[x]), far = x < each ? 0 : Int(was[x - each])
                        let guess: Int
                        switch way {
                        case 1: guess = left
                        case 2: guess = up
                        case 3: guess = (left + up) / 2
                        case 4: let (a, c, d) = (abs(up - far), abs(left - far), abs(left + up - 2 * far)); guess = a <= c && a <= d ? left : c <= d ? up : far
                        default: guess = 0
                        }
                        b[from + 1 + x] = b[from + 1 + x] &+ UInt8(guess)
                    }
                    was = Array(b[from + 1..<from + 1 + row])
                    for x in 0..<n { let o = (y * f.width + x0 + x * dx) * out; for c in 0..<min(parts, out / 2) { (to[o + 2 * c], to[o + 2 * c + 1]) = (was[x * each + 2 * c + 1], was[x * each + 2 * c]) } }
                    from += 1 + row
                }
            }
        }
        return all
    }
    private func pbmPixels(_ f: Frame) -> Data {
        let kind = at(1) - 0x30, w = words(), most = max(1, kind == 1 || kind == 4 ? 1 : w.all[2]), n = f.parts
        var out = Data(count: f.width * f.height * (n == 3 ? 4 : 1)), i = w.end
        let row = (f.width + 7) / 8
        func next() -> Int { while i < data.count, at(i) < 48 || at(i) > 57 { i += 1 }; var v = 0; if kind == 1 { v = at(i) - 48; i += 1 } else { while at(i) >= 48, at(i) <= 57 { v = v * 10 + at(i) - 48; i += 1 } }; return v }
        for p in 0..<f.width * f.height {
            for c in 0..<n {
                var v: Int
                switch kind { case 4: v = at(i + p / f.width * row + p % f.width / 8) >> (7 - p % f.width % 8) & 1; case 5, 6: v = most > 255 ? big(i + 2 * (p * n + c), 2) : at(i + p * n + c); default: v = next() }
                if kind == 1 || kind == 4 { v = 1 - v }
                out[p * (n == 3 ? 4 : 1) + c] = UInt8(min(255, (v * 255 + most / 2) / most))
            }
            if n == 3 { out[4 * p + 3] = 255 }
        }
        return out
    }
    private func tgaPixels(_ f: Frame) -> Data {
        let kind = at(2), table = at(1) == 1, first = little(3, 2), n = table ? little(5, 2) : 0, wide = at(7), each = (at(16) + 7) / 8, own = 18 + at(0), flags = at(17)
        var i = own + n * ((wide + 7) / 8), out = Data(count: f.width * f.height * (f.parts == 1 ? 1 : 4))
        func colour(_ k: Int, _ size: Int) -> (UInt8, UInt8, UInt8, UInt8) {
            if size == 2 { let v = little(k, 2); func five(_ x: Int) -> UInt8 { UInt8((x & 31) * 255 / 31) }; return (five(v >> 10), five(v >> 5), five(v), 255) }
            return (UInt8(at(k + 2)), UInt8(at(k + 1)), UInt8(at(k)), size == 4 && f.isClear ? UInt8(at(k + 3)) : 255)
        }
        var left = 0, same = false, p = 0
        while p < f.width * f.height, i < data.count {
            if kind >= 9, left == 0 { let h = at(i); i += 1; (left, same) = (h & 127 + 1, h & 128 != 0) }
            let x = p % f.width, y = p / f.width, o = (flags & 0x20 != 0 ? y : f.height - 1 - y) * f.width + (flags & 0x10 != 0 ? f.width - 1 - x : x)
            if f.parts == 1 { out[o] = UInt8(at(i)) } else { let c = table ? colour(own + (little(i, each) - first) * ((wide + 7) / 8), (wide + 7) / 8) : colour(i, each); (out[4 * o], out[4 * o + 1], out[4 * o + 2], out[4 * o + 3]) = c }
            p += 1
            if kind >= 9 { left -= 1; if !same || left == 0 { i += each } } else { i += each }
        }
        return out
    }
    /// An icon is a BMP without its first head, and under it a bit for each px that is clear.
    private func iconPixels(_ f: Frame) -> Data {
        let o = f.place!.lowerBound, bits = little(o + 14, 2), n = bits > 8 ? 0 : little(o + 32, 4) == 0 ? 1 << bits : little(o + 32, 4), table = o + little(o, 4), px = table + 4 * n, row = (f.width * bits + 31) / 32 * 4, mask = px + row * f.height, thin = (f.width + 31) / 32 * 4
        var out = Data(count: f.width * f.height * 4), isWhole = true
        for y in 0..<f.height { for x in 0..<f.width {
            let line = px + (f.height - 1 - y) * row, to = 4 * (y * f.width + x)
            let c = bits > 8 ? line + x * bits / 8 : table + 4 * (at(line + x * bits / 8) >> (8 - bits - x * bits % 8) & (1 << bits - 1))
            (out[to], out[to + 1], out[to + 2]) = (UInt8(at(c + 2)), UInt8(at(c + 1)), UInt8(at(c)))
            let a = bits == 32 ? at(c + 3) : 0
            out[to + 3] = UInt8(a)
            if a > 0 { isWhole = false }
        } }
        if isWhole { for y in 0..<f.height { for x in 0..<f.width { out[4 * (y * f.width + x) + 3] = at(mask + (f.height - 1 - y) * thin + x / 8) >> (7 - x % 8) & 1 == 1 ? 0 : 255 } } }
        return out
    }
}
