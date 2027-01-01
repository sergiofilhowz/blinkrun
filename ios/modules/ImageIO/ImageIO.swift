@_exported import CoreGraphics

private func key(_ s: String) -> CFString { s as CFString }
nonisolated(unsafe) public let kCGImageSourceShouldCache = key("kCGImageSourceShouldCache"), kCGImageSourceShouldCacheImmediately = key("kCGImageSourceShouldCacheImmediately"), kCGImageSourceTypeIdentifierHint = key("kCGImageSourceTypeIdentifierHint")
nonisolated(unsafe) public let kCGImageSourceCreateThumbnailFromImageAlways = key("kCGImageSourceCreateThumbnailFromImageAlways"), kCGImageSourceCreateThumbnailFromImageIfAbsent = key("kCGImageSourceCreateThumbnailFromImageIfAbsent")
nonisolated(unsafe) public let kCGImageSourceCreateThumbnailWithTransform = key("kCGImageSourceCreateThumbnailWithTransform"), kCGImageSourceThumbnailMaxPixelSize = key("kCGImageSourceThumbnailMaxPixelSize"), kCGImageSourceSubsampleFactor = key("kCGImageSourceSubsampleFactor")
nonisolated(unsafe) public let kCGImageDestinationLossyCompressionQuality = key("kCGImageDestinationLossyCompressionQuality"), kCGImageDestinationImageMaxPixelSize = key("kCGImageDestinationImageMaxPixelSize")
nonisolated(unsafe) public let kCGImagePropertyPixelWidth = key("PixelWidth"), kCGImagePropertyPixelHeight = key("PixelHeight"), kCGImagePropertyOrientation = key("Orientation"), kCGImagePropertyHasAlpha = key("HasAlpha"), kCGImagePropertyDPIWidth = key("DPIWidth"), kCGImagePropertyDPIHeight = key("DPIHeight")
nonisolated(unsafe) public let kCGImagePropertyExifDictionary = key("{Exif}"), kCGImagePropertyExifDateTimeOriginal = key("DateTimeOriginal"), kCGImagePropertyExifDateTimeDigitized = key("DateTimeDigitized"), kCGImagePropertyTIFFDictionary = key("{TIFF}"), kCGImagePropertyTIFFDateTime = key("DateTime"), kCGImagePropertyGPSDictionary = key("{GPS}")
nonisolated(unsafe) public let kCGImagePropertyGIFDictionary = key("{GIF}"), kCGImagePropertyGIFDelayTime = key("DelayTime"), kCGImagePropertyGIFUnclampedDelayTime = key("UnclampedDelayTime"), kCGImagePropertyGIFLoopCount = key("LoopCount")
nonisolated(unsafe) public let kCGImagePropertyPNGDictionary = key("{PNG}"), kCGImagePropertyPNGInterlaceType = key("InterlaceType"), kCGImagePropertyAPNGDelayTime = key("DelayTime"), kCGImagePropertyAPNGUnclampedDelayTime = key("UnclampedDelayTime"), kCGImagePropertyAPNGLoopCount = key("LoopCount")
nonisolated(unsafe) public let kCGImagePropertyWebPDictionary = key("{WebP}"), kCGImagePropertyWebPDelayTime = key("DelayTime"), kCGImagePropertyWebPUnclampedDelayTime = key("UnclampedDelayTime")
nonisolated(unsafe) public let kCGImagePropertyHEICSDictionary = key("{HEICS}"), kCGImagePropertyHEICSDelayTime = key("DelayTime"), kCGImagePropertyHEICSUnclampedDelayTime = key("UnclampedDelayTime")

@_foreign public enum CGImagePropertyOrientation: UInt32, Sendable { case up = 1, upMirrored, down, downMirrored, leftMirrored, right, rightMirrored, left }
@_foreign public enum CGImageSourceStatus: Int32, Sendable { case statusUnexpectedEOF = -5, statusInvalidData, statusUnknownType, statusReadingHeader, statusIncomplete, statusComplete }

/// The bytes of a picture.
public final class CGImageSource: @unchecked Sendable {
    fileprivate var data: Data { didSet { (header_, frames_) = (nil, nil) } }
    fileprivate init(_ data: Data) { self.data = data }
    private var header_: (width: Int, height: Int, orientation: Int, frames: Int)??, frames_: [(image: CGImage, seconds: Double)]?
    fileprivate var header: (width: Int, height: Int, orientation: Int, frames: Int)? {
        guard kind != nil else { return nil }
        if let known = header_ { return known }
        let h = Painter.header(data)
        header_ = .some(h)
        return h
    }
    fileprivate var frames: [(image: CGImage, seconds: Double)] { if let frames_ { return frames_ }; let f = Painter.frames(data); frames_ = f; return f }
    fileprivate func image(_ at: Int, times: Int = 1) -> CGImage? {
        guard let h = header, at >= 0, at < h.frames else { return nil }
        return h.frames == 1 ? CGImage(file: data, times: times) : frames.indices.contains(at) ? frames[at].image : nil
    }
    fileprivate func properties(_ at: Int) -> [String: Any]? {
        guard let h = header, at >= 0, at < h.frames else { return nil }
        var out: [String: Any] = ["PixelWidth": h.width, "PixelHeight": h.height, "Depth": 8, "ColorModel": "RGB", "ProfileName": "sRGB IEC61966-2.1"]
        if h.orientation != 1 { out["Orientation"] = h.orientation }
        let (exif, tiff) = dates()
        if !exif.isEmpty { out["{Exif}"] = exif }
        if !tiff.isEmpty || h.orientation != 1 { out["{TIFF}"] = h.orientation == 1 ? tiff : tiff.merging(["Orientation": h.orientation]) { $1 } }
        if kind == "public.png", data.count > 28 { out["{PNG}"] = ["InterlaceType": Int(data[data.startIndex + 28])] }
        let name = kind == "com.compuserve.gif" ? "{GIF}" : kind == "org.webmproject.webp" ? "{WebP}" : "{PNG}"
        if h.frames > 1, frames.indices.contains(at) {
            // A picture that says it stands for next to no time stands for a tenth of a second.
            let s = frames[at].seconds
            out[name] = (out[name] as? [String: Any] ?? [:]).merging(["DelayTime": s < 0.011 ? 0.1 : s, "UnclampedDelayTime": s]) { $1 }
        }
        return out
    }
    /// What the camera wrote down of the time, out of the block that is a TIFF file in itself.
    private func dates() -> ([String: Any], [String: Any]) {
        guard let at = data.range(of: Data("Exif\0\0".utf8), in: data.startIndex..<min(data.endIndex, data.startIndex + 65_536))?.upperBound ?? (kind == "public.png" ? data.range(of: Data("eXIf".utf8))?.upperBound : nil) else { return ([:], [:]) }
        let b = [UInt8](data[at..<min(data.endIndex, at + 65_536)])
        guard b.count > 8, b[0] == b[1], b[0] == 0x49 || b[0] == 0x4D else { return ([:], [:]) }
        let little = b[0] == 0x49
        func n(_ i: Int, _ count: Int) -> Int { i >= 0 && i + count <= b.count ? (0..<count).reduce(0) { $0 << 8 | Int(b[i + (little ? count - 1 - $1 : $1)]) } : 0 }
        func fields(_ at: Int) -> [Int: (kind: Int, count: Int, at: Int)] { var out: [Int: (Int, Int, Int)] = [:]; for k in 0..<min(200, n(at, 2)) { let e = at + 2 + 12 * k; out[n(e, 2)] = (n(e + 2, 2), n(e + 4, 4), e + 8) }; return out }
        func words(_ f: (kind: Int, count: Int, at: Int)?) -> String? { f.flatMap { f in let from = f.count > 4 ? n(f.at, 4) : f.at; return f.kind == 2 && from + f.count <= b.count && f.count > 0 ? String(decoding: b[from..<from + f.count - 1], as: UTF8.self) : nil } }
        let first = fields(n(4, 4)), own = first[0x8769].map { fields(n($0.at, 4)) } ?? [:]
        var exif: [String: Any] = [:], tiff: [String: Any] = [:]
        if let s = words(own[0x9003]) { exif["DateTimeOriginal"] = s }
        if let s = words(own[0x9004]) { exif["DateTimeDigitized"] = s }
        if let s = words(own[0x9011]) { exif["OffsetTimeOriginal"] = s }
        if let s = words(first[0x0132]) { tiff["DateTime"] = s }
        if let s = words(first[0x010F]) { tiff["Make"] = s }
        if let s = words(first[0x0110]) { tiff["Model"] = s }
        return (exif, tiff)
    }
    fileprivate var kind: String? {
        func has(_ bytes: [UInt8], at: Int = 0) -> Bool { data.count >= at + bytes.count && data.dropFirst(at).prefix(bytes.count).elementsEqual(bytes) }
        func says(_ s: String, at: Int) -> Bool { has(Array(s.utf8), at: at) }
        return if has([0x89, 0x50, 0x4E, 0x47]) { "public.png" } else if has([0xFF, 0xD8, 0xFF]) { "public.jpeg" } else if says("GIF8", at: 0) { "com.compuserve.gif" } else if says("RIFF", at: 0), says("WEBP", at: 8) { "org.webmproject.webp" }
        else if says("ftyphei", at: 4) || says("ftypmif1", at: 4) || says("ftyphev", at: 4) { "public.heic" } else if says("ftypavi", at: 4) { "public.avif" } else if has([0x49, 0x49, 0x2A, 0]) || has([0x4D, 0x4D, 0, 0x2A]) { "public.tiff" } else if says("BM", at: 0) { "com.microsoft.bmp" }
        else { nil }
    }
}
public func CGImageSourceCreateWithData(_ data: CFData, _ options: CFDictionary?) -> CGImageSource? { CGImageSource(data as Data) }
public func CGImageSourceCreateWithURL(_ url: CFURL, _ options: CFDictionary?) -> CGImageSource? { (try? Data(contentsOf: url as URL)).map(CGImageSource.init) }
public func CGImageSourceCreateIncremental(_ options: CFDictionary?) -> CGImageSource { CGImageSource(Data()) }
public func CGImageSourceUpdateData(_ s: CGImageSource, _ data: CFData, _ final: Bool) { s.data = data as Data }
public func CGImageSourceGetType(_ s: CGImageSource) -> CFString? { s.kind.map { $0 as CFString } }
public func CGImageSourceGetCount(_ s: CGImageSource) -> Int { s.header?.frames ?? 0 }
public func CGImageSourceGetStatus(_ s: CGImageSource) -> CGImageSourceStatus { s.kind == nil ? .statusUnknownType : s.header == nil ? .statusReadingHeader : .statusComplete }
public func CGImageSourceCopyProperties(_ s: CGImageSource, _ options: CFDictionary?) -> CFDictionary? { s.header.map { _ in ["FileSize": s.data.count] as NSDictionary as CFDictionary } }
public func CGImageSourceCopyPropertiesAtIndex(_ s: CGImageSource, _ at: Int, _ options: CFDictionary?) -> CFDictionary? { s.properties(at).map { $0 as NSDictionary as CFDictionary } }
public func CGImageSourceCreateImageAtIndex(_ s: CGImageSource, _ at: Int, _ options: CFDictionary?) -> CGImage? { s.image(at, times: number(asked(options, kCGImageSourceSubsampleFactor)).map { Int($0) } ?? 1) }
private func asked(_ options: CFDictionary?, _ key: CFString) -> Any? { (options as NSDictionary?)?.object(forKey: key as NSString) }
/// Only what an app asks for is made smaller: a small picture stays as large as it is.
public func CGImageSourceCreateThumbnailAtIndex(_ s: CGImageSource, _ at: Int, _ options: CFDictionary?) -> CGImage? {
    guard let h = s.header else { return nil }
    let most = max(1, number(asked(options, kCGImageSourceThumbnailMaxPixelSize)) ?? .infinity), k = min(1, most / Double(max(h.width, h.height)))
    // Of a large one no more is read than twice what is wanted.
    guard let i = s.image(at, times: max(1, Int(1 / (2 * k)))) else { return nil }
    return i.redrawn(width: max(1, Int((Double(h.width) * k).rounded())), height: max(1, Int((Double(h.height) * k).rounded())), orientation: number(asked(options, kCGImageSourceCreateThumbnailWithTransform)) == 1 ? h.orientation : 1)
}

/// Writes PNG and JPEG, one picture to a file.
public final class CGImageDestination: @unchecked Sendable {
    fileprivate let data: NSMutableData?, url: URL?, type: String
    fileprivate var image: CGImage?, looks: [String: Any] = [:]
    fileprivate init?(_ data: NSMutableData?, _ url: URL?, _ type: String) { guard ["public.png", "public.jpeg", "public.jpg"].contains(type) else { unready("writing an image file of the kind \(type)") }; (self.data, self.url, self.type) = (data, url, type) }
    fileprivate func add(_ i: CGImage, _ p: CFDictionary?) {
        guard image == nil else { unready("writing several pictures into one image file") }
        image = i
        if let d = p as NSDictionary? { for (k, v) in d { if let k = k as? String { looks[k] = v } } }
    }
}
public func CGImageDestinationCreateWithData(_ data: CFMutableData, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? { CGImageDestination(data as NSMutableData, nil, type as String) }
public func CGImageDestinationCreateWithURL(_ url: CFURL, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? { CGImageDestination(nil, url as URL, type as String) }
public func CGImageDestinationAddImage(_ d: CGImageDestination, _ image: CGImage, _ properties: CFDictionary?) { d.add(image, properties) }
public func CGImageDestinationAddImageFromSource(_ d: CGImageDestination, _ s: CGImageSource, _ at: Int, _ properties: CFDictionary?) { if let i = s.image(at) { d.add(i.redrawn(width: i.width, height: i.height, orientation: s.header?.orientation ?? 1), properties) } }
public func CGImageDestinationSetProperties(_ d: CGImageDestination, _ properties: CFDictionary?) {}
@discardableResult public func CGImageDestinationFinalize(_ d: CGImageDestination) -> Bool {
    guard var i = d.image else { return false }
    if let most = number(d.looks["kCGImageDestinationImageMaxPixelSize"]), most < Double(max(i.width, i.height)) { let k = most / Double(max(i.width, i.height)); i = i.redrawn(width: max(1, Int((Double(i.width) * k).rounded())), height: max(1, Int((Double(i.height) * k).rounded())), orientation: 1) }
    let file = d.type == "public.png" ? Painter.png(i, interlaced: number((d.looks["{PNG}"] as? NSDictionary)?.object(forKey: "InterlaceType" as NSString)) == 1) : Painter.jpeg(i, CGFloat(number(d.looks["kCGImageDestinationLossyCompressionQuality"]) ?? 0.8))
    let whole = told(file, Notes.block(d.looks), d.type == "public.png")
    if let to = d.data { to.append(whole); return true }
    return (try? whole.write(to: d.url!)) != nil
}
/// What is written down beside a picture, as a camera does it: a TIFF file in itself.
private enum Notes {
    static let first: [(tag: Int, name: String)] = [(0x010E, "ImageDescription"), (0x010F, "Make"), (0x0110, "Model"), (0x0131, "Software"), (0x0132, "DateTime"), (0x013B, "Artist"), (0x8298, "Copyright")]
    static let own: [(tag: Int, name: String)] = [(0x9003, "DateTimeOriginal"), (0x9004, "DateTimeDigitized"), (0x9011, "OffsetTimeOriginal"), (0x9012, "OffsetTimeDigitized")]
    private static func said(_ v: Any?) -> [String: Any] { var out: [String: Any] = [:]; if let d = v as? NSDictionary { for (k, v) in d { if let k = k as? String { out[k] = v } } }; return out }
    private static func two(_ n: Int) -> [UInt8] { [UInt8(n & 255), UInt8(n >> 8 & 255)] }
    private static func four(_ n: Int) -> [UInt8] { two(n & 0xFFFF) + two(n >> 16) }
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
    static func block(_ looks: [String: Any]) -> [UInt8]? {
        let tiff = said(looks["{TIFF}"]), exif = said(looks["{Exif}"]), way = number(looks["Orientation"]) ?? number(tiff["Orientation"]) ?? 1
        for (k, all) in [(tiff, first), (exif, own)] { for name in k.keys where name != "Orientation" && !all.contains(where: { $0.name == name }) { unready("writing \(name) beside a picture") as Void } }
        for name in ["{GPS}", "{IPTC}"] where looks[name] != nil { unready("writing \(name) beside a picture") as Void }
        func words(_ k: [String: Any], _ all: [(tag: Int, name: String)]) -> [(tag: Int, kind: Int, count: Int, value: [UInt8])] { all.compactMap { one in (k[one.name] as? String).map { s in let b = Array(s.utf8) + [0]; return (one.tag, 2, b.count, b) } } }
        var fields = words(tiff, first)
        let more = words(exif, own)
        if way != 1 { fields.append((0x0112, 3, 1, two(Int(way)))) }
        if fields.isEmpty, more.isEmpty { return nil }
        if !more.isEmpty { fields.append((0x8769, 4, 1, four(0))) }
        var all = list(fields, at: 8)
        if !more.isEmpty { fields[fields.count - 1].value = four(8 + all.count); let end = 8 + all.count; all = list(fields, at: 8) + list(more, at: end) }
        return [0x49, 0x49, 0x2A, 0] + four(8) + all
    }
}
/// The file with the notes in the place for them.
private func told(_ file: Data, _ notes: [UInt8]?, _ isPNG: Bool) -> Data {
    guard let notes else { return file }
    func four(_ n: UInt32) -> [UInt8] { [UInt8(n >> 24), UInt8(n >> 16 & 255), UInt8(n >> 8 & 255), UInt8(n & 255)] }
    let b = [UInt8](file)
    if isPNG {
        // After the first chunk, which has the size.
        var chunk = Array("eXIf".utf8)
        chunk += notes
        var sum: UInt32 = 0xFFFF_FFFF
        for one in chunk { sum ^= UInt32(one); for _ in 0..<8 { sum = sum & 1 == 1 ? sum >> 1 ^ 0xEDB8_8320 : sum >> 1 } }
        var all = Array(b[0..<33])
        all += four(UInt32(notes.count))
        all += chunk
        all += four(~sum)
        all += b[33...]
        return Data(all)
    }
    // Before all else but for what says that it is a JPEG.
    let at = b.count > 6 && b[2] == 0xFF && b[3] == 0xE0 ? 4 + (Int(b[4]) << 8 | Int(b[5])) : 2, size = notes.count + 8
    var all = Array(b[0..<at])
    all += [0xFF, 0xE1, UInt8(size >> 8), UInt8(size & 255)] as [UInt8]
    all += Array("Exif".utf8)
    all += [0, 0] as [UInt8]
    all += notes
    all += b[at...]
    return Data(all)
}
