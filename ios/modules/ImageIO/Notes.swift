import CoreGraphics

// What is written down beside a picture: the block of a camera, which is a TIFF file in itself (Exif), that of news agencies (IPTC), and the
// few words of XMP that say what neither of the two has room for.

enum Notes {
    /// How a value lies in its field: letters, whole numbers, fractions, bytes; `list` where there may be several.
    enum Kind { case words, short, long, byte, part, signed, degrees, time, version, said, bytes, shorts, parts, byteList }
    typealias Names = [(tag: Int, name: String, kind: Kind)]
    static let tiff: Names = [(0x0102, "BitsPerSample", .shorts), (0x0103, "Compression", .short), (0x0106, "PhotometricInterpretation", .short), (0x010D, "DocumentName", .words), (0x010E, "ImageDescription", .words), (0x010F, "Make", .words), (0x0110, "Model", .words),
        (0x0112, "Orientation", .short), (0x011A, "XResolution", .part), (0x011B, "YResolution", .part), (0x0128, "ResolutionUnit", .short), (0x0131, "Software", .words), (0x0132, "DateTime", .words), (0x013B, "Artist", .words), (0x013C, "HostComputer", .words),
        (0x013E, "WhitePoint", .parts), (0x013F, "PrimaryChromaticities", .parts), (0x0142, "TileWidth", .long), (0x0143, "TileLength", .long), (0x8298, "Copyright", .words)]
    static let exif: Names = [(0x829A, "ExposureTime", .part), (0x829D, "FNumber", .part), (0x8822, "ExposureProgram", .short), (0x8824, "SpectralSensitivity", .words), (0x8827, "ISOSpeedRatings", .shorts), (0x8830, "SensitivityType", .short),
        (0x8831, "StandardOutputSensitivity", .long), (0x8832, "RecommendedExposureIndex", .long), (0x8833, "ISOSpeed", .long), (0x9000, "ExifVersion", .version), (0x9003, "DateTimeOriginal", .words), (0x9004, "DateTimeDigitized", .words),
        (0x9010, "OffsetTime", .words), (0x9011, "OffsetTimeOriginal", .words), (0x9012, "OffsetTimeDigitized", .words), (0x9101, "ComponentsConfiguration", .byteList), (0x9102, "CompressedBitsPerPixel", .part), (0x9201, "ShutterSpeedValue", .signed),
        (0x9202, "ApertureValue", .part), (0x9203, "BrightnessValue", .signed), (0x9204, "ExposureBiasValue", .signed), (0x9205, "MaxApertureValue", .part), (0x9206, "SubjectDistance", .part), (0x9207, "MeteringMode", .short), (0x9208, "LightSource", .short),
        (0x9209, "Flash", .short), (0x920A, "FocalLength", .part), (0x9214, "SubjectArea", .shorts), (0x9286, "UserComment", .said), (0x9290, "SubsecTime", .words), (0x9291, "SubsecTimeOriginal", .words), (0x9292, "SubsecTimeDigitized", .words),
        (0xA000, "FlashPixVersion", .version), (0xA001, "ColorSpace", .short), (0xA002, "PixelXDimension", .long), (0xA003, "PixelYDimension", .long), (0xA004, "RelatedSoundFile", .words), (0xA20B, "FlashEnergy", .part),
        (0xA20E, "FocalPlaneXResolution", .part), (0xA20F, "FocalPlaneYResolution", .part), (0xA210, "FocalPlaneResolutionUnit", .short), (0xA214, "SubjectLocation", .shorts), (0xA215, "ExposureIndex", .part), (0xA217, "SensingMethod", .short),
        (0xA300, "FileSource", .byte), (0xA301, "SceneType", .byte), (0xA401, "CustomRendered", .short), (0xA402, "ExposureMode", .short), (0xA403, "WhiteBalance", .short), (0xA404, "DigitalZoomRatio", .part), (0xA405, "FocalLenIn35mmFilm", .short),
        (0xA406, "SceneCaptureType", .short), (0xA407, "GainControl", .short), (0xA408, "Contrast", .short), (0xA409, "Saturation", .short), (0xA40A, "Sharpness", .short), (0xA40C, "SubjectDistRange", .short), (0xA420, "ImageUniqueID", .words),
        (0xA430, "CameraOwnerName", .words), (0xA431, "BodySerialNumber", .words), (0xA432, "LensSpecification", .parts), (0xA433, "LensMake", .words), (0xA434, "LensModel", .words), (0xA435, "LensSerialNumber", .words), (0xA460, "CompositeImage", .short)]
    static let gps: Names = [(0, "GPSVersion", .byteList), (1, "LatitudeRef", .words), (2, "Latitude", .degrees), (3, "LongitudeRef", .words), (4, "Longitude", .degrees), (5, "AltitudeRef", .byte), (6, "Altitude", .part), (7, "TimeStamp", .time),
        (8, "Satellites", .words), (9, "Status", .words), (10, "MeasureMode", .words), (11, "DOP", .part), (12, "SpeedRef", .words), (13, "Speed", .part), (14, "TrackRef", .words), (15, "Track", .part), (16, "ImgDirectionRef", .words), (17, "ImgDirection", .part),
        (18, "MapDatum", .words), (19, "DestLatitudeRef", .words), (20, "DestLatitude", .degrees), (21, "DestLongitudeRef", .words), (22, "DestLongitude", .degrees), (23, "DestBearingRef", .words), (24, "DestBearing", .part), (25, "DestDistanceRef", .words),
        (26, "DestDistance", .part), (27, "ProcessingMethod", .said), (28, "AreaInformation", .said), (29, "DateStamp", .words), (30, "Differental", .short), (31, "HPositioningError", .part)]
    /// The fields of news agencies by their number, and whether there may be several.
    static let iptc: [(tag: Int, name: String, many: Bool)] = [(3, "ObjectTypeReference", false), (4, "ObjectAttributeReference", true), (5, "ObjectName", false), (7, "EditStatus", false), (10, "Urgency", false), (12, "SubjectReference", true), (15, "Category", false),
        (20, "SupplementalCategory", true), (22, "FixtureIdentifier", false), (25, "Keywords", true), (26, "ContentLocationCode", true), (27, "ContentLocationName", true), (30, "ReleaseDate", false), (35, "ReleaseTime", false), (37, "ExpirationDate", false),
        (38, "ExpirationTime", false), (40, "SpecialInstructions", false), (55, "DateCreated", false), (60, "TimeCreated", false), (62, "DigitalCreationDate", false), (63, "DigitalCreationTime", false), (65, "OriginatingProgram", false), (70, "ProgramVersion", false),
        (75, "ObjectCycle", false), (80, "Byline", true), (85, "BylineTitle", true), (90, "City", false), (92, "SubLocation", false), (95, "Province/State", false), (100, "Country/PrimaryLocationCode", false), (101, "Country/PrimaryLocationName", false),
        (103, "OriginalTransmissionReference", false), (105, "Headline", false), (110, "Credit", false), (115, "Source", false), (116, "CopyrightNotice", false), (118, "Contact", true), (120, "Caption/Abstract", false), (122, "Writer/Editor", true)]

    // MARK: Reading

    /// The fields of a TIFF file, or of a block that is one, whose first list is at `first` or where its head says.
    /// The file of the small picture that is in the list after the first, if all of it is there.
    static func small(_ d: Data) -> Data? {
        func n(_ i: Int, _ count: Int) -> Int { (0..<count).reduce(0) { let k = d.startIndex + i + (d.first == 0x49 ? count - 1 - $1 : $1); return $0 << 8 | (k < d.endIndex ? Int(d[k]) : 0) } }
        guard d.count > 8, case let first = n(4, 4), first > 0, case let next = n(first + 2 + 12 * n(first, 2), 4), next > 0, next < d.count else { return nil }
        var from = 0, size = 0
        for k in 0..<min(100, n(next, 2)) { let e = next + 2 + 12 * k; if n(e, 2) == 0x201 { from = n(e + 8, 4) } else if n(e, 2) == 0x202 { size = n(e + 8, 4) } }
        return from > 0 && size > 0 && from + size <= d.count ? Data(d[(d.startIndex + from)..<(d.startIndex + from + size)]) : nil
    }
    static func read(_ d: Data, first: Int? = nil) -> [String: [String: Any]] {
        guard d.count > 8 else { return [:] }
        func byte(_ i: Int) -> Int { i >= 0 && i < d.count ? Int(d[d.startIndex + i]) : 0 }
        guard byte(0) == byte(1), byte(0) == 0x49 || byte(0) == 0x4D else { return [:] }
        let little = byte(0) == 0x49
        func n(_ i: Int, _ count: Int) -> Int { (0..<count).reduce(0) { $0 << 8 | byte(i + (little ? count - 1 - $1 : $1)) } }
        func list(_ at: Int, _ names: Names) -> (said: [String: Any], all: [Int: Int]) {
            var out: [String: Any] = [:], all: [Int: Int] = [:]
            for k in 0..<min(500, n(at, 2)) {
                let e = at + 2 + 12 * k, tag = n(e, 2), kind = n(e + 2, 2), count = min(n(e + 4, 4), d.count), each = [1, 1, 1, 2, 4, 8, 1, 1, 2, 4, 8, 4, 8][min(12, kind)], from = each * count > 4 ? n(e + 8, 4) : e + 8
                all[tag] = n(e + 8, 4)
                // Fractions of other kinds than a pair of whole numbers say nothing, as at Apple's.
                guard let name = names.first(where: { $0.tag == tag }), count > 0, kind < 11 else { continue }
                func number(_ i: Int) -> NSNumber {
                    let p = from + each * i
                    switch kind {
                    case 5: let b = n(p + 4, 4); return NSNumber(value: b == 0 ? 0 : Double(n(p, 4)) / Double(b))
                    case 10: let b = Int32(truncatingIfNeeded: n(p + 4, 4)); return NSNumber(value: b == 0 ? 0 : Double(Int32(truncatingIfNeeded: n(p, 4))) / Double(b))
                    case 8: return NSNumber(value: Int(Int16(truncatingIfNeeded: n(p, 2))))
                    case 9: return NSNumber(value: Int(Int32(truncatingIfNeeded: n(p, 4))))
                    default: return NSNumber(value: n(p, each))
                    }
                }
                func bytes() -> [UInt8] { (0..<count * each).map { UInt8(byte(from + $0)) } }
                func words(_ b: ArraySlice<UInt8>) -> String { String(decoding: b.prefix { $0 != 0 }, as: UTF8.self) }
                let v: Any? = switch name.kind {
                case .words: words(bytes()[...])
                case .said: { let b = bytes(); return b.count > 8 ? b.starts(with: Array("UNICODE".utf8)) ? String(decoding: stride(from: 8, to: b.count - 1, by: 2).map { little ? UInt16(b[$0 + 1]) << 8 | UInt16(b[$0]) : UInt16(b[$0]) << 8 | UInt16(b[$0 + 1]) }, as: UTF16.self) : words(b[8...]) : nil }()
                case .version: Array(bytes().drop { $0 == 48 }.map { NSNumber(value: Int($0) - 48) })
                case .degrees: count < 3 ? number(0) : NSNumber(value: number(0).doubleValue + (number(1).doubleValue + number(2).doubleValue / 60) / 60)
                case .time: count < 3 ? nil : (0..<3).map { let s = number($0).intValue; return s < 10 ? "0\(s)" : "\(s)" }.joined(separator: ":")
                case .shorts, .parts, .byteList: (0..<min(count, 1000)).map(number)
                case .bytes: Data(bytes())
                default: number(0)
                }
                if let v { out[name.name] = v }
            }
            return (out, all)
        }
        let (top, tags) = list(first ?? n(4, 4), tiff)
        var out: [String: [String: Any]] = [:]
        var t = top
        t["BitsPerSample"] = nil
        if !t.isEmpty { out["{TIFF}"] = t }
        if let at = tags[0x8769] { let e = list(at, exif).said; if !e.isEmpty { out["{Exif}"] = e } }
        if let at = tags[0x8825] { let g = list(at, gps).said; if !g.isEmpty { out["{GPS}"] = g } }
        return out
    }
    static func agency(_ b: [UInt8]) -> [String: Any] {
        var out: [String: Any] = [:], i = 0
        while i + 5 <= b.count, b[i] == 0x1C {
            let n = Int(b[i + 3]) << 8 | Int(b[i + 4]), to = min(b.count, i + 5 + n)
            if b[i + 1] == 2, let f = iptc.first(where: { $0.tag == b[i + 2] }) { let s = String(decoding: b[i + 5..<to], as: UTF8.self); if f.many { out[f.name] = (out[f.name] as? [String] ?? []) + [s] } else { out[f.name] = s } }
            i = to
        }
        return out
    }
    /// What XMP says of who made it, what it shows and by which words it is found.
    static func packet(_ b: [UInt8]) -> [String: Any] {
        let s = String(decoding: b, as: UTF8.self)
        func all(_ k: String) -> [String] {
            guard let a = s.range(of: "<\(k)>"), let z = s.range(of: "</\(k)>", range: a.upperBound..<s.endIndex) else { return [] }
            return s[a.upperBound..<z.lowerBound].components(separatedBy: "<rdf:li").dropFirst().compactMap { p in
                guard let from = p.firstIndex(of: ">"), let to = p.range(of: "</rdf:li>") else { return nil }
                return [("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&apos;", "'"), ("&amp;", "&")].reduce(String(p[p.index(after: from)..<to.lowerBound])) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
            }
        }
        var out: [String: Any] = [:]
        if case let l = all("dc:subject"), !l.isEmpty { out["Keywords"] = l }
        if case let l = all("dc:creator"), !l.isEmpty { out["Byline"] = l }
        if let l = all("dc:description").first { out["Caption/Abstract"] = l }
        return out
    }

    // MARK: Writing

    static func said(_ v: Any?) -> [String: Any] { var out: [String: Any] = [:]; if let d = v as? NSDictionary { for (k, v) in d { if let k = k as? String, !(v is NSNull) { out[k] = v } } }; return out }
    private static func two(_ n: Int) -> [UInt8] { [UInt8(n >> 8 & 255), UInt8(n & 255)] }
    private static func four(_ n: Int) -> [UInt8] { two(n >> 16 & 0xFFFF) + two(n & 0xFFFF) }
    /// The shortest fraction that is as good as the number.
    static func fraction(_ x: Double) -> (Int, Int) {
        guard x.isFinite, x != 0 else { return (0, 1) }
        var (a, b, c, d, v) = (1, 0, 0, 1, abs(x))
        while true {
            let w = Int(min(v.rounded(.down), 1e9))
            let (p, q) = (w * a + c, w * b + d)
            guard p < 1 << 31, q <= 1_000_000 else { break }
            (c, d, a, b) = (a, b, p, q)
            if abs(Double(p) / Double(q) - abs(x)) < 1e-9 * abs(x) || v == Double(w) { break }
            v = 1 / (v - Double(w))
        }
        return (x < 0 ? -a : a, max(1, b))
    }
    private static func field(_ v: Any, _ k: Kind) -> (kind: Int, count: Int, value: [UInt8])? {
        func n(_ v: Any) -> Double? { (v as? NSNumber)?.doubleValue ?? (v as? String).flatMap(Double.init) }
        func whole(_ v: Any) -> Int? { n(v).flatMap { $0.isFinite ? Int($0) : nil } }
        func part(_ x: Double) -> [UInt8] { let (a, b) = fraction(x); return four(a) + four(b) }
        let list = v as? [Any] ?? [v]
        switch k {
        case .words: return (v as? String ?? n(v).map { "\($0)" }).map { let b = Array($0.utf8) + [0]; return (2, b.count, b) }
        case .short: return whole(v).map { (3, 1, two($0)) }
        case .long: return whole(v).map { (4, 1, four($0)) }
        case .byte: return whole(list.first ?? 0).map { (7, 1, [UInt8(truncatingIfNeeded: $0)]) }
        case .part: return n(v).map { (5, 1, part($0)) }
        case .signed: return n(v).map { (10, 1, part($0)) }
        case .shorts: let l = list.compactMap(whole); return l.isEmpty ? nil : (3, l.count, l.flatMap(two))
        case .parts: let l = list.compactMap(n); return l.isEmpty ? nil : (5, l.count, l.flatMap(part))
        case .byteList: let l = list.compactMap(whole); return l.isEmpty ? nil : (7, l.count, l.map { UInt8(truncatingIfNeeded: $0) })
        case .version: let l = (v as? String).map { $0.compactMap(\.wholeNumberValue) } ?? list.compactMap(whole); return l.isEmpty ? nil : (7, 4, [UInt8](repeating: 48, count: max(0, 4 - l.count)) + l.prefix(4).map { UInt8(48 + $0 % 10) })
        case .said: return (v as? String).map { s in let b = s.utf8.allSatisfy { $0 < 128 } ? Array("ASCII\0\0\0".utf8) + Array(s.utf8) : Array("UNICODE\0".utf8) + s.utf16.flatMap { two(Int($0)) }; return (7, b.count, b) }
        case .degrees: return n(v).map { x in let x = abs(x), a = x.rounded(.down), m = ((x - a) * 60 + 1e-9).rounded(.down); return (5, 3, four(Int(a)) + four(1) + four(Int(m)) + four(1) + four(Int((max(0, (x - a) * 60 - m) * 6000).rounded())) + four(100)) }
        case .time: return (v as? String).map { s in let p = s.split(separator: ":").map { Double($0) ?? 0 } + [0, 0, 0]; return (5, 3, p.prefix(3).flatMap(part)) }
        case .bytes: return (v as? Data).map { (7, $0.count, [UInt8]($0)) }
        }
    }
    private static func fields(_ d: [String: Any], _ names: Names, _ whole: String) -> [(tag: Int, kind: Int, count: Int, value: [UInt8])] {
        for k in d.keys where !names.contains(where: { $0.name == k }) && !k.hasPrefix("MakerNote") { unready("writing \(k) of \(whole) beside a picture") as Void }
        return names.compactMap { one in d[one.name].flatMap { field($0, one.kind) }.map { (one.tag, $0.kind, $0.count, $0.value) } }
    }
    /// A list of fields that starts at `at`; what has no room in its field follows the list.
    private static func list(_ fields: [(tag: Int, kind: Int, count: Int, value: [UInt8])], at: Int) -> [UInt8] {
        var head = two(fields.count), rest: [UInt8] = []
        for f in fields.sorted(by: { $0.tag < $1.tag }) {
            head += two(f.tag) + two(f.kind) + four(f.count)
            if f.value.count <= 4 { head += f.value + [UInt8](repeating: 0, count: 4 - f.value.count); continue }
            head += four(at + 6 + 12 * fields.count + rest.count)
            rest += f.value + (f.value.count % 2 == 1 ? [0] : [])
        }
        return head + four(0) + rest
    }
    typealias Field = (tag: Int, kind: Int, count: Int, value: [UInt8])
    struct Page { var tiff: [String: Any] = [:], exif: [String: Any] = [:], gps: [String: Any] = [:], more: [Field] = [], px: [UInt8] = [] }
    /// The block: of each picture its px, the fields of the picture itself, then those of the camera and of the place. `more` are fields that are
    /// known as they are, but for where the px begin.
    static func block(_ pages: [Page]) -> [UInt8] {
        var out: [UInt8] = [0x4D, 0x4D, 0, 0x2A, 0, 0, 0, 0], link = 4
        for p in pages {
            var own = fields(p.tiff.filter { !["Compression", "PhotometricInterpretation", "TileWidth", "TileLength", "BitsPerSample"].contains($0.key) }, Self.tiff, "{TIFF}") + p.more
            let parts = [(0x8769, fields(p.exif, Self.exif, "{Exif}")), (0x8825, fields(p.gps, Self.gps, "{GPS}"))].filter { !$0.1.isEmpty }
            for (tag, _) in parts { own.append((tag, 4, 1, four(0))) }
            if let i = own.firstIndex(where: { $0.tag == 273 }) { own[i].value = four(out.count) }
            out += p.px
            let start = out.count
            out.replaceSubrange(link..<link + 4, with: four(start))
            // Where the lists lie is known once the first has been measured.
            var at = start + list(own, at: start).count, rest: [UInt8] = []
            for (tag, f) in parts { own[own.firstIndex { $0.tag == tag }!].value = four(at); let l = list(f, at: at); rest += l; at += l.count }
            out += list(own, at: start) + rest
            link = start + 2 + 12 * own.count
            if out.count % 2 == 1 { out.append(0) }
        }
        return out
    }
    static func agency(_ d: [String: Any]) -> [UInt8] {
        var out: [UInt8] = []
        for k in d.keys where !iptc.contains(where: { $0.name == k }) { unready("writing \(k) of {IPTC} beside a picture") as Void }
        for f in iptc { for v in d[f.name].map({ $0 as? [Any] ?? [$0] }) ?? [] { let b = Array("\(v)".utf8).prefix(32_000); out += [0x1C, 2, UInt8(f.tag)] + two(b.count) + b } }
        return out.isEmpty ? [] : [0x1C, 1, 0x5A, 0, 3, 0x1B, 0x25, 0x47] + out
    }
    static func packet(_ d: [String: Any]) -> [UInt8] {
        func safe(_ v: Any) -> String { "\(v)".replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;") }
        func part(_ k: String, _ kind: String, _ v: Any?, _ more: String = "") -> String { guard let v else { return "" }; return "<\(k)><rdf:\(kind)>" + (v as? [Any] ?? [v]).map { "<rdf:li\(more)>\(safe($0))</rdf:li>" }.joined() + "</rdf:\(kind)></\(k)>" }
        return Array(("<x:xmpmeta xmlns:x=\"adobe:ns:meta/\"><rdf:RDF xmlns:rdf=\"http://www.w3.org/1999/02/22-rdf-syntax-ns#\"><rdf:Description rdf:about=\"\" xmlns:dc=\"http://purl.org/dc/elements/1.1/\">" + part("dc:creator", "Seq", d["Byline"]) + part("dc:subject", "Bag", d["Keywords"])
            + part("dc:description", "Alt", d["Caption/Abstract"], " xml:lang=\"x-default\"") + "</rdf:Description></rdf:RDF></x:xmpmeta>").utf8)
    }
}
