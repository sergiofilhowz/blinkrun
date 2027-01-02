@_spi(Modules) import CoreGraphics
@_exported import CoreVideo
@_exported import ImageIO
@_spi(Modules) import Metal

/// A recipe for a picture: nothing is made of it until a context is asked to.
public class CIImage: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let box: Box, from: [CIImage], make: (Box, Render) -> Piece
    /// Px as the file has them, for who looks between them.
    private(set) var raw: ((Box, Render) -> Piece)?
    /// How far beyond a part this one looks at those before it.
    let reach: Int
    private var turned: (from: CIImage, by: CGAffineTransform)?
    fileprivate(set) var isNearest = false
    public private(set) var properties: [String: Any] = [:]
    public private(set) var cgImage: CGImage?, url: URL?, colorSpace: CGColorSpace?, pixelBuffer: CVPixelBuffer?, metalTexture: (any MTLTexture)?
    /// How much brighter than white it gets, if that is known, and how bright it is all in all.
    public private(set) var contentHeadroom: Float = 0, contentAverageLightLevel: Float = 0
    /// Whether it is known to cover all.
    public private(set) var isOpaque = false
    func taken(_ t: any MTLTexture) { metalTexture = t }
    public func settingContentHeadroom(_ h: Float) -> CIImage { let i = CIImage(like: self); i.contentHeadroom = h >= 1 ? h : 0; return i }
    public func settingContentAverageLightLevel(_ v: Float) -> CIImage { let i = CIImage(like: self); i.contentAverageLightLevel = max(0, v); return i }
    init(_ b: Box, _ from: [CIImage] = [], reach: Int = 0, raw: ((Box, Render) -> Piece)? = nil, _ make: @escaping (Box, Render) -> Piece) {
        (box, self.from, self.make, self.raw) = (b, from, make, raw)
        self.reach = min(Box.far, reach + (from.map(\.reach).max() ?? 0))
    }
    private func same(_ o: CIImage) -> Self { (properties, cgImage, url, colorSpace, pixelBuffer, isNearest, turned) = (o.properties, o.cgImage, o.url, o.colorSpace, o.pixelBuffer, o.isNearest, o.turned); (metalTexture, contentHeadroom, contentAverageLightLevel, isOpaque) = (o.metalTexture, o.contentHeadroom, o.contentAverageLightLevel, o.isOpaque); return self }
    private convenience init(like o: CIImage) { self.init(o.box, o.from, reach: o.reach, raw: o.raw, o.make); _ = same(o) }

    // MARK: Out of what

    public convenience init(cgImage c: CGImage) { self.init(cgImage: c, options: nil) }
    public convenience init(cgImage c: CGImage, options: [CIImageOption: Any]?) {
        // Without a space the numbers are light already.
        let bare = options?[.colorSpace] is NSNull
        func read(_ b: Box, _ lit: Bool) -> Piece {
            let p = Piece(b), w = c.width, h = c.height
            c.pixels.withUnsafeBufferPointer { s in
                Light.bytes.withUnsafeBufferPointer { light in
                    for y in b.y0..<b.y1 {
                        var i = ((h - 1 - y) * w + b.x0) * 4
                        let to = p.row(y)
                        for x in 0..<p.width {
                            let a = s[i + 3]
                            if a == 255, lit { to[x] = Four(light[Int(s[i])], light[Int(s[i + 1])], light[Int(s[i + 2])], 1) } else if a > 0 {
                                let c = Four(Float(s[i]), Float(s[i + 1]), Float(s[i + 2]), Float(a)) / 255
                                to[x] = lit ? Light.from(c) : c
                            }
                            i += 4
                        }
                    }
                }
            }
            return p
        }
        self.init(Box(0, 0, c.width, c.height), raw: bare ? nil : { b, _ in read(b, false) }) { b, r in
            let p = read(b, !r.isCoded && !bare)
            if !bare, !r.isCoded, !r.isLight { for i in 0..<p.count { p.px[i] = r.taken(p.px[i]) } }
            return p
        }
        (cgImage, colorSpace, isNearest) = (c, bare ? nil : c.colorSpace, options?[.nearestSampling] as? Bool ?? false)
        isOpaque = [.none, .noneSkipFirst, .noneSkipLast].contains(c.alphaInfo)
        if let p = options?[.properties] as? [String: Any] { properties = p }
    }
    private convenience init?(_ s: CGImageSource?, _ options: [CIImageOption: Any]?) {
        // No file that is read here has another picture of that kind in it.
        if let options, CIImageOption.others.contains(where: { options[$0] as? Bool == true }) { return nil }
        guard let s, let c = CGImageSourceCreateImageAtIndex(s, 0, nil) else { return nil }
        let p = CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [String: Any] ?? [:]
        let i = CIImage(cgImage: c, options: options)
        if options?[.applyOrientationProperty] as? Bool == true, let n = p["Orientation"] as? Int, n > 1 { let t = i.oriented(forExifOrientation: Int32(n)); self.init(like: t) } else { self.init(like: i) }
        properties = options?[.properties] as? [String: Any] ?? p
    }
    public convenience init?(data: Data) { self.init(data: data, options: nil) }
    public convenience init?(data: Data, options: [CIImageOption: Any]?) { self.init(CGImageSourceCreateWithData(data as CFData, nil), options) }
    public convenience init?(contentsOf u: URL) { self.init(contentsOf: u, options: nil) }
    public convenience init?(contentsOf u: URL, options: [CIImageOption: Any]?) { self.init(CGImageSourceCreateWithURL(u as CFURL, nil), options); url = u }
    public convenience init(cgImageSource s: CGImageSource, index: Int, options: [CIImageOption: Any]?) { if let c = CGImageSourceCreateImageAtIndex(s, index, nil) { self.init(cgImage: c, options: options) } else { self.init() } }
    public convenience init(bitmapData d: Data, bytesPerRow: Int, size: CGSize, format f: CIFormat, colorSpace: CGColorSpace?) {
        let (w, h) = (Int(size.width), Int(size.height)), last = CGImageAlphaInfo.premultipliedLast.rawValue, first = CGImageAlphaInfo.premultipliedFirst.rawValue, little = CGBitmapInfo.byteOrder32Little.rawValue
        let (each, info): (Int, UInt32) = switch f { case .RGBA8: (32, last); case .RGBX8: (32, CGImageAlphaInfo.noneSkipLast.rawValue); case .BGRA8: (32, first | little); case .ARGB8: (32, first); case .ABGR8: (32, last | little); case .L8, .R8: (8, 0); default: unready("pictures of Core Image from px of the format \(f.rawValue)") }
        let space = each == 8 ? CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)! : colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!
        guard let p = CGDataProvider(data: d as CFData), let c = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: each, bytesPerRow: bytesPerRow, space: space, bitmapInfo: CGBitmapInfo(rawValue: info), provider: p, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { self.init(); return }
        self.init(cgImage: c, options: colorSpace == nil ? [.colorSpace: NSNull()] : nil)
    }
    public convenience init(cvPixelBuffer b: CVPixelBuffer) { self.init(cvPixelBuffer: b, options: nil) }
    public convenience init(cvImageBuffer b: CVImageBuffer) { self.init(cvPixelBuffer: b, options: nil) }
    public convenience init(cvPixelBuffer b: CVPixelBuffer, options: [CIImageOption: Any]?) {
        let row = CVPixelBufferGetBytesPerRow(b), h = CVPixelBufferGetHeight(b), size = CGSize(width: CVPixelBufferGetWidth(b), height: h), kind = CVPixelBufferGetPixelFormatType(b)
        let given = options?[.colorSpace], space = given is NSNull ? nil : (given as AnyObject?) as? CGColorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)
        if let (d, row) = CIImage.lit(b) { self.init(bitmapData: d, bytesPerRow: row, size: size, format: .RGBA8, colorSpace: space) } else {
            guard let f = CIFormat(video: kind), [.BGRA8, .RGBA8, .ARGB8, .R8].contains(f), let at = CVPixelBufferGetBaseAddress(b) else { unready("pictures of Core Image from frames of video of the kind \(kind)") }
            self.init(bitmapData: Data(bytes: at, count: row * h), bytesPerRow: row, size: size, format: f, colorSpace: space)
        }
        (pixelBuffer, cgImage) = (b, nil)
    }
    /// A frame that has its light and its colours apart, in a half of the rows and columns, as cameras and films give them.
    private static func lit(_ b: CVPixelBuffer) -> (Data, Int)? {
        let kind = CVPixelBufferGetPixelFormatType(b), full = kind == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        guard full || kind == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, let ys = CVPixelBufferGetBaseAddressOfPlane(b, 0), let cs = CVPixelBufferGetBaseAddressOfPlane(b, 1) else { return nil }
        let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b), yRow = CVPixelBufferGetBytesPerRowOfPlane(b, 0), cRow = CVPixelBufferGetBytesPerRowOfPlane(b, 1)
        let (r, g): (Float, Float) = switch CVBufferCopyAttachment(b, kCVImageBufferYCbCrMatrixKey, nil) as? String { case "ITU_R_601_4": (0.299, 0.587); case "ITU_R_2020": (0.2627, 0.678); default: (0.2126, 0.7152) }
        let bl = 1 - r - g, up: Float = full ? 1 : 255 / 219, low: Float = full ? 0 : 16, far: Float = full ? 1 : 255 / 224
        var out = Data(count: w * h * 4)
        out.withUnsafeMutableBytes { o in
            let o = o.bindMemory(to: UInt8.self), ys = ys.assumingMemoryBound(to: UInt8.self), cs = cs.assumingMemoryBound(to: UInt8.self)
            for y in 0..<h { for x in 0..<w {
                let c = cs + y / 2 * cRow + x / 2 * 2, l = (Float(ys[y * yRow + x]) - low) * up, u = (Float(c[0]) - 128) * far, v = (Float(c[1]) - 128) * far
                let red = l + 2 * (1 - r) * v, blue = l + 2 * (1 - bl) * u, green = (l - r * red - bl * blue) / g, at = (y * w + x) * 4
                (o[at], o[at + 1], o[at + 2], o[at + 3]) = (UInt8(max(0, min(255, red)) + 0.5), UInt8(max(0, min(255, green)) + 0.5), UInt8(max(0, min(255, blue)) + 0.5), 255)
            } }
        }
        return (out, w * 4)
    }
    public convenience init(color c: CIColor) { self.init(.all) { b, r in let p = Piece(b), v = r.color(c); for i in 0..<p.count { p.px[i] = v }; return p }; isOpaque = c.alpha == 1 }
    public override convenience init() { self.init(.none) { b, _ in Piece(b) } }
    public class func empty() -> CIImage { CIImage() }
    public static let black = CIImage(color: .black), white = CIImage(color: .white), gray = CIImage(color: .gray), red = CIImage(color: .red), green = CIImage(color: .green), blue = CIImage(color: .blue), cyan = CIImage(color: .cyan), magenta = CIImage(color: .magenta), yellow = CIImage(color: .yellow), clear = CIImage(color: .clear)
    public required convenience init?(coder: NSCoder) { nil }
    public func encode(with coder: NSCoder) {}
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone?) -> Any { self }
    public var extent: CGRect { box == .none ? .null : box.rect }
    public override var description: String { let b = box; return b == .all ? "<CIImage: extent [infinite]>" : "<CIImage: extent [\(b.x0) \(b.y0) \(b.width) \(b.height)]>" }

    // MARK: Made of others

    public func cropped(to r: CGRect) -> CIImage {
        let b = Box(r).cut(box)
        return (b == box ? self : CIImage(b, [self], raw: raw) { $1.paint(self, $0) }.same(self).plainly()).fading(at: r)
    }
    /// Px at an edge that runs through them are there in part.
    private func fading(at r: CGRect) -> CIImage {
        if r.isInfinite || [r.minX, r.minY, r.maxX, r.maxY].allSatisfy({ $0 == $0.rounded() || !$0.isFinite }) { return self }
        let (l, d, e, u) = (Float(r.minX), Float(r.minY), Float(r.maxX), Float(r.maxY))
        return CIImage(box, [self]) { k, s in
            let p = s.paint(self, k).own
            func part(_ v: Int, _ a: Float, _ z: Float) -> Float { within(min(Float(v) + 1, z) - max(Float(v), a)) }
            for y in k.y0..<k.y1 { let t = p.row(y), h = part(y, d, u); for x in 0..<p.width { t[x] *= h * part(k.x0 + x, l, e) } }
            return p
        }
    }
    private func plainly() -> CIImage { turned = nil; return self }
    public func clampedToExtent() -> CIImage { clamped(to: extent) }
    /// The px at the edges go on without end.
    public func clamped(to r: CGRect) -> CIImage {
        let e = Box(r).cut(box)
        if e.isEmpty || e.isEndless { return self }
        func wider(_ b: Box, _ paint: (Box) -> Piece) -> Piece {
            func near(_ v: Int, _ a: Int, _ z: Int) -> Int { min(z - 1, max(a, v)) }
            let c = Box(x0: near(b.x0, e.x0, e.x1), y0: near(b.y0, e.y0, e.y1), x1: near(b.x1 - 1, e.x0, e.x1) + 1, y1: near(b.y1 - 1, e.y0, e.y1) + 1), p = paint(c)
            if c == b { return p }
            let o = Piece(b)
            for y in b.y0..<b.y1 { let s = p.row(near(y, c.y0, c.y1)), t = o.row(y); for x in b.x0..<b.x1 { t[x - b.x0] = s[near(x, c.x0, c.x1) - c.x0] } }
            return o
        }
        return CIImage(.all, [self], raw: raw.map { raw in { b, k in wider(b) { raw($0, k) } } }) { b, k in wider(b) { k.paint(self, $0) } }
    }
    public func samplingNearest() -> CIImage { let i = CIImage(like: self); i.isNearest = true; return i }
    public func samplingLinear() -> CIImage { let i = CIImage(like: self); i.isNearest = false; return i }
    public func transformed(by t: CGAffineTransform, highQualityDownsample: Bool) -> CIImage { transformed(by: t) }
    public func transformed(by t: CGAffineTransform) -> CIImage {
        if let turned { return turned.from.transformed(by: turned.by.concatenating(t)) }
        if t == .identity { return self }
        let out = box == .all ? .all : Box(extent.applying(t))
        let o: CIImage
        if (t.a, t.b, t.c, t.d) == (1, 0, 0, 1), t.tx == t.tx.rounded(), t.ty == t.ty.rounded() {
            let (x, y) = (Int(t.tx), Int(t.ty))
            func moved(_ b: Box, _ p: Piece) -> Piece { let o = Piece(b); o.px.update(from: p.px, count: o.count); return o }
            o = CIImage(out, [self], raw: raw.map { raw in { b, k in moved(b, raw(b.moved(-x, -y), k)) } }) { b, k in moved(b, k.paint(self, b.moved(-x, -y))) }
        } else {
            let i = t.inverted(), (a, b, c, d, x, y) = (Float(i.a), Float(i.b), Float(i.c), Float(i.d), Float(i.tx), Float(i.ty))
            let needs: (Box) -> Box = { Box($0.rect.applying(i)).more(1) }
            if b == 0, c == 0, !box.isEndless, !box.isEmpty {
                // Made larger the edges stay sharp.
                let lo = Two(Float(box.x0), Float(box.y0)) + 0.5, hi = Two(Float(box.x1), Float(box.y1)) - 0.5
                o = warped(to: out, reach: 0, needs: { needs($0).more(1) }) { pointwiseMin(hi, pointwiseMax(lo, Two(a * $0.x + x, d * $0.y + y))) }.fading(at: extent.applying(t))
            } else {
                o = warped(to: out, reach: 0, needs: needs) { Two(a * $0.x + c * $0.y + x, b * $0.x + d * $0.y + y) }
            }
        }
        (o.turned, o.properties, o.colorSpace) = ((self, t), properties, colorSpace)
        return o
    }
    /// Each px from another place: `at` says which, `needs` what a part may look at.
    func warped(to out: Box, reach: Int = Box.far, needs: ((Box) -> Box)? = nil, _ at: @escaping (Two) -> Two) -> CIImage {
        CIImage(out, [self], reach: reach) { b, k in
            let p = Piece(b), look = k.look(self, needs.map { $0(b) } ?? (self.box.isEndless ? Self.touched(b, at) : self.box))
            for y in b.y0..<b.y1 { let t = p.row(y); for x in 0..<p.width { t[x] = look(at(Two(Float(b.x0 + x) + 0.5, Float(y) + 0.5))) } }
            return p
        }
    }
    /// Each px by where it is.
    func placed(_ f: @escaping (Two, Four) -> Four) -> CIImage {
        CIImage(box, [self]) { b, k in let p = k.paint(self, b).own; for y in b.y0..<b.y1 { let t = p.row(y); for x in 0..<p.width { t[x] = f(Two(Float(b.x0 + x) + 0.5, Float(y) + 0.5), t[x]) } }; return p }
    }
    /// What a part looks at of a picture without end, by a few of its px.
    private static func touched(_ b: Box, _ at: (Two) -> Two) -> Box {
        var lo = Two(repeating: .infinity), hi = -lo
        for y in 0...16 { for x in 0...16 { let p = at(Two(Float(b.x0), Float(b.y0)) + Two(Float(b.width * x), Float(b.height * y)) / 16); if p.x.isFinite, p.y.isFinite { (lo, hi) = (pointwiseMin(lo, p), pointwiseMax(hi, p)) } } }
        guard lo.x <= hi.x else { return .none }
        return Box(CGRect(x: CGFloat(lo.x), y: CGFloat(lo.y), width: CGFloat(hi.x - lo.x), height: CGFloat(hi.y - lo.y))).more(4 + max(b.width, b.height) / 16).cut(Box.all)
    }
    /// Each px out of the one that is there.
    func mapped(_ f: @escaping (Render) -> (Four) -> Four) -> CIImage {
        CIImage(box, [self]) { b, k in let p = k.paint(self, b).own, f = f(k); for i in 0..<p.count { p.px[i] = f(p.px[i]) }; return p }.same(self).plainly().notRaw()
    }
    private func notRaw() -> CIImage { (cgImage, pixelBuffer) = (nil, nil); return self }
    /// A function of the colour alone, and never of how much it covers.
    func colored(_ f: @escaping (Render) -> (Four) -> Four) -> CIImage { mapped { k in let f = f(k); return { c in if c.w == 0 { return c }; var o = f(straight(c)); o.w = c.w; return covering(o) } } }
    /// Each px out of those of two pictures.
    func joined(_ b: CIImage, to out: Box? = nil, _ f: @escaping (Four, Four) -> Four) -> CIImage {
        CIImage(out ?? box.with(b.box), [self, b]) { c, k in let p = k.paint(self, c).own, q = k.paint(b, c); for i in 0..<p.count { p.px[i] = f(p.px[i], q.px[i]) }; return p }
    }
    public func composited(over b: CIImage) -> CIImage { joined(b) { s, d in s + d * (1 - s.w) } }
    public func premultiplyingAlpha() -> CIImage { mapped { _ in { c in var o = c * c.w; o.w = c.w; return o } } }
    public func unpremultiplyingAlpha() -> CIImage { mapped { _ in { c in c.w == 0 ? c : straight(c) } } }
    public func settingAlphaOne(in r: CGRect) -> CIImage { let w = Box(r).cut(box); return CIImage(w, [self]) { b, k in let p = k.paint(self, b).own, c = b.cut(w); if !c.isEmpty { for y in c.y0..<c.y1 { for x in c.x0..<c.x1 { p.row(y)[x - b.x0].w = 1 } } }; return p } }
    public func applyingGaussianBlur(sigma: Double) -> CIImage { blurred(Float(sigma)) }
    public func applyingFilter(_ name: String, parameters: [String: Any] = [:]) -> CIImage { guard let f = CIFilter(name: name) else { return self }; f.setValue(self, forKey: kCIInputImageKey); for (k, v) in parameters { f.setValue(v, forKey: k) }; return f.outputImage ?? CIImage() }
    public func insertingIntermediate() -> CIImage { self }
    public func insertingIntermediate(cache: Bool) -> CIImage { self }
    public func settingProperties(_ p: [AnyHashable: Any]) -> CIImage { let i = CIImage(like: self); for (k, v) in p { if let k = k as? String { i.properties[k] = v } }; return i }
    public func matchedToWorkingSpace(from s: CGColorSpace) -> CIImage? { let n = Numbers(s); return colored { k in { c in straight(k.taken(n.light(of: c))) } } }
    public func matchedFromWorkingSpace(to s: CGColorSpace) -> CIImage? { let n = Numbers(s); return colored { k in k.toLight { c in n.from(light: c) } } }
    public func orientationTransform(for o: CGImagePropertyOrientation) -> CGAffineTransform {
        let w = CGFloat(box.width), h = CGFloat(box.height)
        return switch o {
        case .up: .identity
        case .upMirrored: CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: w, ty: 0)
        case .down: CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: w, ty: h)
        case .downMirrored: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: h)
        case .leftMirrored: CGAffineTransform(a: 0, b: -1, c: -1, d: 0, tx: h, ty: w)
        case .right: CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: w)
        case .rightMirrored: CGAffineTransform(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0)
        case .left: CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: h, ty: 0)
        }
    }
    public func orientationTransform(forExifOrientation n: Int32) -> CGAffineTransform { CGImagePropertyOrientation(rawValue: UInt32(n)).map(orientationTransform) ?? .identity }
    public func oriented(_ o: CGImagePropertyOrientation) -> CIImage { transformed(by: orientationTransform(for: o)) }
    public func oriented(forExifOrientation n: Int32) -> CIImage { transformed(by: orientationTransform(forExifOrientation: n)) }
    public func regionOfInterest(for i: CIImage, in r: CGRect) -> CGRect { r }
    public func autoAdjustmentFilters() -> [CIFilter] { unready("what Core Image would do to a photo by itself") }
    public func autoAdjustmentFilters(options: [String: Any]?) -> [CIFilter] { autoAdjustmentFilters() }
}
