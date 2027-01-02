@_exported @_spi(Modules) import CoreGraphics

@_foreign public enum CGImagePropertyOrientation: UInt32, Sendable { case up = 1, upMirrored, down, downMirrored, leftMirrored, right, rightMirrored, left }
@_foreign public enum CGImageSourceStatus: Int32, Sendable { case statusUnexpectedEOF = -5, statusInvalidData, statusUnknownType, statusReadingHeader, statusIncomplete, statusComplete }

/// As the older half of the system has values: numbers as objects, whatever they are asked for as.
private func object(_ v: Any) -> Any {
    switch v {
    case let n as NSNumber: n
    case let d as [String: Any]: object(d)
    case let l as [Any]: l.map(object) as NSArray
    default: v
    }
}
private func object(_ d: [String: Any]) -> NSDictionary { let o = NSMutableDictionary(); for (k, v) in d { o[k as NSString] = object(v) }; return o }
private func asked(_ options: CFDictionary?, _ key: CFString) -> Any? { (options as NSDictionary?)?.object(forKey: key as NSString) }

// MARK: Reading

/// The bytes of a picture, and what they say.
public final class CGImageSource: @unchecked Sendable {
    fileprivate var data: Data { didSet { (file_, notes_, paper_) = (nil, nil, nil) } }
    /// False while more of it is to come.
    fileprivate var isWhole = true
    fileprivate init(_ data: Data) { self.data = data }
    private var file_: PictureFile??, notes_: [String: [String: Any]]?
    fileprivate var file: PictureFile? { if let file_ { return file_ }; let f = PictureFile(data); file_ = .some(f); return f }
    /// A file of pages has no pictures to give, but small ones of its pages.
    private var paper_: CGPDFDocument??
    fileprivate var paper: CGPDFDocument? {
        if let paper_ { return paper_ }
        let p = isWhole && data.starts(with: [0x25, 0x50, 0x44, 0x46]) ? CGDataProvider(data: data as CFData).flatMap(CGPDFDocument.init) : nil
        paper_ = .some(p)
        return p
    }
    fileprivate var kind: String? { PictureFile.type(of: data) ?? (paper == nil ? nil : "com.adobe.pdf") }
    /// The head of a JPEG without what follows: said to hold a picture, of which nothing is known.
    private var isHead: Bool { kind == "public.jpeg" && file?.frames.isEmpty != false }
    fileprivate var count: Int { isWhole ? isHead ? 1 : file?.frames.count ?? paper?.numberOfPages ?? 0 : kind == nil ? 0 : max(1, file?.frames.count ?? 0) }
    fileprivate func image(_ at: Int, times: Int = 1) -> CGImage? {
        guard let f = file, f.frames.indices.contains(at) else { return nil }
        let i = f.image(at, times: times)
        // Of a part of one it can't be said that it covers everything.
        if !isWhole, file?.type != "public.png" || file!.frames[at].isClear { i?.isPart() }
        return i
    }
    private var notes: [String: [String: Any]] {
        if let notes_ { return notes_ }
        guard let f = file else { return [:] }
        var n = f.exif.map { Notes.read(Data($0)) } ?? [:]
        var a = f.xmp.map(Notes.packet) ?? [:]
        if let b = f.iptc { a.merge(Notes.agency(b)) { $1 } }
        if !a.isEmpty { n["{IPTC}"] = a }
        if let w = a["Caption/Abstract"], f.xmp != nil, n["{TIFF}"] != nil || PictureFile.isPacked(f.type) { n["{TIFF}", default: [:]]["ImageDescription"] = n["{TIFF}"]?["ImageDescription"] ?? w }
        notes_ = n
        return n
    }
    fileprivate func turned(_ at: Int) -> Int { (notes["{TIFF}"]?["Orientation"] ?? properties(at)?["Orientation"]).flatMap(number).map { Int($0) } ?? 1 }
    /// The small picture that the block of a camera has in its second list.
    fileprivate var beside: CGImage? {
        guard let f = file, !f.frames.isEmpty, let i = f.exif.flatMap({ Notes.small(Data($0)) }).flatMap({ CGImage(file: $0) }) else { return nil }
        if !isWhole { i.isPart() }
        return i
    }
    fileprivate func properties(_ at: Int) -> [String: Any]? {
        guard let f = file, f.frames.indices.contains(at) else { return at == 0 && isHead || paper?.page(at: at + 1) != nil ? [:] : nil }
        let g = f.frames[at]
        var out: [String: Any] = ["PixelWidth": g.width, "PixelHeight": g.height, "Depth": g.bits, "ColorModel": g.parts == 1 ? "Gray" : g.parts == 4 ? "CMYK" : "RGB"]
        // Of a JPEG of which more is to come it can't be said that it covers everything.
        if g.isClear || !isWhole && f.type == "public.jpeg" { out["HasAlpha"] = true } else if g.table != nil { out["IsIndexed"] = true }
        if let p = f.profileName { out["ProfileName"] = p }
        for (k, v) in g.says { out[k] = v }
        for (k, v) in g.fields > 0 ? Notes.read(data, first: g.fields).merging(notes.filter { $0.key == "{IPTC}" }) { $1 } : notes {
            // Of HEIC the file itself knows how it is turned, whatever the camera wrote down.
            if g.extra["Orientation"] != nil, let a = out[k] as? [String: Any], let b = v as? [String: Any] { out[k] = b.merging(a) { $1 } } else { out[k] = v }
        }
        var dpi = f.dpi
        if let t = out["{TIFF}"] as? [String: Any] {
            if let o = t["Orientation"] { out["Orientation"] = o }
            if let x = number(t["XResolution"]), x > 0, case let u = number(t["ResolutionUnit"]) ?? 2, u > 1 { let k = u == 3 ? 2.54 : 1; dpi = (x * k, (number(t["YResolution"]) ?? x) * k) }
            // A PNG has words of its own for a few of these.
            if f.type == "public.png", f.xmp != nil { out["{PNG}"] = ["Artist": "Author", "ImageDescription": "Description", "Software": "Software", "Copyright": "Copyright"].reduce(into: out["{PNG}"] as? [String: Any] ?? [:]) { if let v = t[$1.key] { $0[$1.value] = v } } }
        }
        if let dpi { (out["DPIWidth"], out["DPIHeight"]) = (Double(dpi.0), Double(dpi.1)) }
        for (k, v) in g.extra where k != "type" { out[k] = v }
        return out
    }
    fileprivate var whole: [String: Any] { var out: [String: Any] = file?.extra ?? [:]; out["FileSize"] = data.count; for (k, v) in file?.says ?? [:] { out[k] = v }; if let paper { out["{PDF}"] = paper.said }; return out }
}
public func CGImageSourceGetTypeID() -> CFTypeID { 0x494D47 }
public func CGImageSourceCreateWithData(_ data: CFData, _ options: CFDictionary?) -> CGImageSource? { CGImageSource(data as Data) }
public func CGImageSourceCreateWithURL(_ url: CFURL, _ options: CFDictionary?) -> CGImageSource? { (try? Data(contentsOf: url as URL)).map(CGImageSource.init) }
public func CGImageSourceCreateWithDataProvider(_ p: CGDataProvider, _ options: CFDictionary?) -> CGImageSource? { p.data.map { CGImageSource($0 as Data) } }
public func CGImageSourceCreateIncremental(_ options: CFDictionary?) -> CGImageSource { let s = CGImageSource(Data()); s.isWhole = false; return s }
public func CGImageSourceUpdateData(_ s: CGImageSource, _ data: CFData, _ final: Bool) { (s.isWhole, s.data) = (final, data as Data) }
public func CGImageSourceUpdateDataProvider(_ s: CGImageSource, _ p: CGDataProvider, _ final: Bool) { if let d = p.data { CGImageSourceUpdateData(s, d, final) } }
public func CGImageSourceCopyTypeIdentifiers() -> CFArray { kindsRead.split(whereSeparator: \.isWhitespace).map { String($0) as NSString } as NSArray as CFArray }
public func CGImageSourceSetAllowableTypes(_ t: CFArray) -> OSStatus { 0 }
public func CGImageSourceGetType(_ s: CGImageSource) -> CFString? { s.kind.map { $0 as CFString } }
public func CGImageSourceGetCount(_ s: CGImageSource) -> Int { s.count }
public func CGImageSourceGetPrimaryImageIndex(_ s: CGImageSource) -> Int { s.file?.primary ?? 0 }
public func CGImageSourceGetStatus(_ s: CGImageSource) -> CGImageSourceStatus { s.data.isEmpty || s.kind == nil ? .statusInvalidData : !s.isWhole ? .statusIncomplete : s.count == 0 ? .statusInvalidData : .statusComplete }
public func CGImageSourceGetStatusAtIndex(_ s: CGImageSource, _ at: Int) -> CGImageSourceStatus { s.data.isEmpty ? .statusUnexpectedEOF : s.kind == nil || at >= s.count ? .statusUnknownType : s.isWhole ? .statusComplete : .statusIncomplete }
public func CGImageSourceCopyProperties(_ s: CGImageSource, _ options: CFDictionary?) -> CFDictionary? { s.kind == nil ? nil : object(s.whole) as CFDictionary }
public func CGImageSourceCopyPropertiesAtIndex(_ s: CGImageSource, _ at: Int, _ options: CFDictionary?) -> CFDictionary? { s.properties(at).map { object($0) as CFDictionary } }
public func CGImageSourceCreateImageAtIndex(_ s: CGImageSource, _ at: Int, _ options: CFDictionary?) -> CGImage? { s.image(at, times: number(asked(options, kCGImageSourceSubsampleFactor)).map { Int($0) } ?? 1) }
public func CGImageSourceRemoveCacheAtIndex(_ s: CGImageSource, _ at: Int) {}
/// How far things are, and how bright they may be, is in files of HEIC alone.
public func CGImageSourceCopyAuxiliaryDataInfoAtIndex(_ s: CGImageSource, _ at: Int, _ kind: CFString) -> CFDictionary? { nil }
/// Only what an app asks for is made smaller: a small picture stays as large as it is.
public func CGImageSourceCreateThumbnailAtIndex(_ s: CGImageSource, _ at: Int, _ options: CFDictionary?) -> CGImage? {
    if let p = s.paper?.page(at: at + 1) {
        let turned = p.rotationAngle % 180 != 0, b = p.getBoxRect(.cropBox).size, size = turned ? CGSize(width: b.height, height: b.width) : b
        guard size.width > 0, size.height > 0 else { return nil }
        let k = min(1, most(options) / max(size.width, size.height)), w = max(1, (size.width * k).rounded()), h = max(1, (size.height * k).rounded())
        let c = CGContext(data: nil, width: Int(w), height: Int(h), bitsPerComponent: 8, bytesPerRow: (4 * Int(w) + 15) / 16 * 16, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue)
        c?.setFillColor(CGColor(gray: 1, alpha: 1))
        c?.fill(CGRect(x: 0, y: 0, width: w, height: h))
        c?.scaleBy(x: w / size.width, y: h / size.height)
        c?.concatenate(p.getDrawingTransform(.cropBox, rect: CGRect(origin: .zero, size: size), rotate: 0, preserveAspectRatio: true))
        c?.drawPDFPage(p)
        return c?.makeImage()
    }
    guard let f = s.file else { return nil }
    let turns = number(asked(options, kCGImageSourceCreateThumbnailWithTransform)) == 1
    // A camera leaves a small one beside the large one.
    let always = number(asked(options, kCGImageSourceCreateThumbnailFromImageAlways)) == 1, most = most(options)
    // Who doesn't say how large gets one of the large one's size, or with `always` the large one itself.
    if always, !turns, most == .infinity { return s.image(at) }
    if !always, most < .infinity, at == 0, let own = s.beside {
        let k = min(1, most / Double(max(own.width, own.height)))
        return own.redrawn(width: max(1, Int((Double(own.width) * k).rounded())), height: max(1, Int((Double(own.height) * k).rounded())), orientation: turns ? s.turned(at) : 1).asThumbnail(of: own)
    }
    guard f.frames.indices.contains(at), f.frames[at].width > 0, f.frames[at].height > 0 else { return nil }
    let g = f.frames[at], k = min(1, most / Double(max(g.width, g.height)))
    // Of a large one no more is read than twice what is wanted.
    guard let i = s.image(at, times: max(1, Int(1 / (2 * k)))) else { return nil }
    let o = i.redrawn(width: max(1, Int((Double(g.width) * k).rounded())), height: max(1, Int((Double(g.height) * k).rounded())), orientation: turns ? s.turned(at) : 1)
    return o.asThumbnail(of: i)
}

// MARK: Writing

/// Pictures on their way to a file.
public final class CGImageDestination: @unchecked Sendable {
    fileprivate let put: (Data) -> Bool, type: String, count: Int
    fileprivate var all: [Shown] = [], whole: [String: Any] = [:], isTooMuch = false, isDone = false
    fileprivate init?(_ type: String, _ count: Int, _ put: @escaping (Data) -> Bool) {
        guard kindsWritten.split(whereSeparator: \.isWhitespace).contains(Substring(type)), count >= 0 else { return nil }
        // Kinds that hold one picture don't promise more.
        if count > 1, ["public.jpeg", "com.microsoft.bmp"].contains(type) { return nil }
        (self.type, self.count, self.put) = (type, count, put)
    }
    fileprivate func add(_ i: CGImage, _ looks: [String: Any]) {
        guard all.count < max(1, count) else { isTooMuch = true; return }
        var i = i
        if let most = number(looks["kCGImageDestinationImageMaxPixelSize"]), most >= 1, most < Double(max(i.width, i.height)) { let k = most / Double(max(i.width, i.height)); i = i.redrawn(width: max(1, Int((Double(i.width) * k).rounded())), height: max(1, Int((Double(i.height) * k).rounded())), orientation: 1) }
        all.append(Shown(image: i, looks: looks))
    }
}
public func CGImageDestinationGetTypeID() -> CFTypeID { 0x494D48 }
public func CGImageDestinationCopyTypeIdentifiers() -> CFArray { kindsWritten.split(whereSeparator: \.isWhitespace).map { String($0) as NSString } as NSArray as CFArray }
public func CGImageDestinationCreateWithData(_ data: CFMutableData, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? { CGImageDestination(type as String, count) { (data as NSMutableData).append($0); return true } }
public func CGImageDestinationCreateWithURL(_ url: CFURL, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? { CGImageDestination(type as String, count) { (try? $0.write(to: url as URL)) != nil } }
public func CGImageDestinationCreateWithDataConsumer(_ c: CGDataConsumer, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? { CGImageDestination(type as String, count) { c.put([UInt8]($0)); return true } }
public func CGImageDestinationAddImage(_ d: CGImageDestination, _ image: CGImage, _ properties: CFDictionary?) { d.add(image, Notes.said(properties)) }
public func CGImageDestinationAddImageFromSource(_ d: CGImageDestination, _ s: CGImageSource, _ at: Int, _ properties: CFDictionary?) {
    guard let i = s.image(at) else { return }
    // All that it said of itself goes along, but for what is said anew; nothing at all takes something away.
    var looks = s.properties(at) ?? [:]
    for k in ["{PNG}", "{JFIF}", "{8BIM}", "{TGA}", "{GIF}", "{WebP}", "ProfileName", "Depth", "ColorModel", "HasAlpha", "IsIndexed", "PixelWidth", "PixelHeight"] where k != "{GIF}" && k != "{PNG}" || s.count == 1 { looks[k] = nil }
    for (k, v) in properties as NSDictionary? ?? [:] {
        guard let k = k as? String else { continue }
        if v is NSNull { looks[k] = nil } else if v is NSDictionary, let was = looks[k] as? [String: Any] { var w = was; for (a, b) in v as! NSDictionary { if let a = a as? String { w[a] = b is NSNull ? nil : b } }; looks[k] = w } else { looks[k] = v }
    }
    if looks["Orientation"] != nil, var t = looks["{TIFF}"] as? [String: Any] { t["Orientation"] = looks["Orientation"]; looks["{TIFF}"] = t }
    d.add(i, looks)
}
public func CGImageDestinationAddAuxiliaryDataInfo(_ d: CGImageDestination, _ kind: CFString, _ info: CFDictionary) { unready("what is beside a picture, such as how far things are, in a file") }
public func CGImageDestinationSetProperties(_ d: CGImageDestination, _ properties: CFDictionary?) { d.whole.merge(Notes.said(properties)) { $1 } }
@discardableResult public func CGImageDestinationFinalize(_ d: CGImageDestination) -> Bool {
    // Fewer than were promised are a file too, more are none.
    guard !d.all.isEmpty, !d.isTooMuch, !d.isDone else { return false }
    d.isDone = true
    // What holds for the whole file holds for each that says nothing else.
    for i in d.all.indices { d.all[i].looks.merge(d.whole) { a, b in if let a = a as? NSDictionary, let b = b as? NSDictionary { return Notes.said(b).merging(Notes.said(a)) { $1 } }; return a } }
    func one() -> Shown { if d.all.count > 1 { unready("several pictures in one file of the kind \(d.type)") }; return d.all[0] }
    switch d.type {
    case "public.jpeg": return d.put(Files.jpeg(one()))
    case "public.png":
        // Several are one that moves only if something is said of that, and else the first alone.
        let whole = Notes.said(d.whole["{PNG}"]), moves = whole["LoopCount"] != nil || d.all.contains { let p = $0.said("{PNG}"); return p["DelayTime"] != nil || p["UnclampedDelayTime"] != nil }
        return d.put(Files.png(moves ? d.all : [d.all[0]], whole))
    case "com.compuserve.gif": return d.put(Files.gif(d.all, Notes.said(d.whole["{GIF}"])))
    case "public.tiff": return d.put(Files.tiff(d.all))
    case "com.microsoft.bmp": return d.put(Files.bmp(one()))
    case "com.adobe.pdf": return d.put(Files.pdf(d.all))
    case "public.heic": return d.put(Files.heic(d.all, moves: nil))
    case "public.heics": return d.put(Files.heic(d.all, moves: Notes.said(d.whole["{HEICS}"])))
    case "com.microsoft.dds", "public.pvr": return false
    case "com.microsoft.ico":
        // What is no size of an icon is left out.
        let all = d.all.filter { $0.image.width == $0.image.height && $0.image.width <= 256 && $0.image.width % 8 == 0 }
        return !all.isEmpty && d.put(Files.ico(all))
    case "com.apple.icns": return Files.icns(d.all).map(d.put) ?? false
    default: unready("writing an image file of the kind \(d.type)")
    }
}
/// The longest side that is asked for. Where none is, or 0, a picture is taken as large as it is.
private func most(_ options: CFDictionary?) -> Double { number(asked(options, kCGImageSourceThumbnailMaxPixelSize)).flatMap { $0 > 0 ? max(1, $0) : nil } ?? .infinity }
