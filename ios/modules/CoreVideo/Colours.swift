@_spi(Modules) import CoreGraphics
import Foundation

// The colours of a frame as red, green and blue, and back: whoever shows one, draws one or makes another kind of it goes by here.

private func weights(_ matrix: String?) -> (Float, Float) { switch matrix { case "ITU_R_601_4": (0.299, 0.587); case "ITU_R_2020": (0.2627, 0.678); default: (0.2126, 0.7152) } }
private func order(_ p: (r: Int, g: Int, b: Int, a: Int)) -> UInt64 { UInt64(p.r | p.g << 8 | p.b << 16 | p.a << 24) }
/// By the painter, where it is in this program: 1 and 2 from light and colours to px, 3 and 4 back; 2 and 4 with the whole range
private func quickly(_ what: UInt64, _ b: CVPixelBuffer, _ px: UInt, _ r: Float, _ g: Float, row: Int? = nil, _ p: (r: Int, g: Int, b: Int, a: Int) = (0, 1, 2, 3)) -> Bool {
    func plane(_ i: Int) -> [UInt64] { [UInt64(UInt(bitPattern: CVPixelBufferGetBaseAddressOfPlane(b, i)!)), UInt64(CVPixelBufferGetBytesPerRowOfPlane(b, i))] }
    let w = UInt64(CVPixelBufferGetWidth(b)), h = UInt64(CVPixelBufferGetHeight(b))
    return Painter.colours([what | order(p) << 8] + plane(0) + plane(1) + [UInt64(px), row.map { UInt64($0) } ?? w * 4, w, h, UInt64(r.bitPattern), UInt64(g.bitPattern)])
}
/// A frame that has its light and its colours apart, in a half of the rows and columns, as cameras and films give them.
@_spi(Modules) public func _lit(_ b: CVPixelBuffer) -> (Data, Int)? {
    let kind = CVPixelBufferGetPixelFormatType(b), full = kind == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
    guard full || kind == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, let ys = CVPixelBufferGetBaseAddressOfPlane(b, 0), let cs = CVPixelBufferGetBaseAddressOfPlane(b, 1) else { return nil }
    let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b), yRow = CVPixelBufferGetBytesPerRowOfPlane(b, 0), cRow = CVPixelBufferGetBytesPerRowOfPlane(b, 1)
    let (r, g) = weights(CVBufferCopyAttachment(b, kCVImageBufferYCbCrMatrixKey, nil) as? String)
    let bl = 1 - r - g, up: Float = full ? 1 : 255 / 219, low: Float = full ? 0 : 16, far: Float = full ? 1 : 255 / 224
    // Of each byte: its light, and what its colour brings to the red, to the green and to the blue. A film has thirty frames a second,
    // so a px is a few sums and no call.
    let of = UnsafeMutablePointer<Float>.allocate(capacity: 5 * 256)
    defer { of.deallocate() }
    for i in 0..<256 {
        let c = (Float(i) - 128) * far
        (of[i], of[256 + i], of[512 + i]) = ((Float(i) - low) * up + 0.5, 2 * (1 - r) * c, -r * 2 * (1 - r) * c / g)
        (of[768 + i], of[1024 + i]) = (-bl * 2 * (1 - bl) * c / g, 2 * (1 - bl) * c)
    }
    var out = Data(count: w * h * 4)
    if out.withUnsafeMutableBytes({ quickly(full ? 2 : 1, b, UInt(bitPattern: $0.baseAddress!), r, g) }) { return (out, w * 4) }
    out.withUnsafeMutableBytes { o in
        var t = o.baseAddress!.assumingMemoryBound(to: UInt8.self), y = 0
        let ys = ys.assumingMemoryBound(to: UInt8.self), cs = cs.assumingMemoryBound(to: UInt8.self)
        while y < h {
            let light = ys + y * yRow, colour = cs + y / 2 * cRow
            var x = 0
            while x < w {
                let c = colour + (x & ~1), l = of[Int(light[x])], u = Int(c[0]), v = Int(c[1])
                let red = l + of[256 + v], green = l + of[512 + v] + of[768 + u], blue = l + of[1024 + u]
                t[0] = red <= 0 ? 0 : red >= 255 ? 255 : UInt8(red)
                t[1] = green <= 0 ? 0 : green >= 255 ? 255 : UInt8(green)
                t[2] = blue <= 0 ? 0 : blue >= 255 ? 255 : UInt8(blue)
                t[3] = 255
                t += 4
                x += 1
            }
            y += 1
        }
    }
    return (out, w * 4)
}
private func places(_ kind: OSType) -> (r: Int, g: Int, b: Int, a: Int)? { switch kind { case kCVPixelFormatType_32BGRA: (2, 1, 0, 3); case kCVPixelFormatType_32RGBA: (0, 1, 2, 3); case kCVPixelFormatType_32ARGB: (1, 2, 3, 0); case kCVPixelFormatType_32ABGR: (3, 2, 1, 0); default: nil } }
/// The same px with their four bytes in another order
private func _turned(_ from: UnsafePointer<UInt8>, _ fromRow: Int, _ a: (r: Int, g: Int, b: Int, a: Int), _ to: UnsafeMutablePointer<UInt8>, _ toRow: Int, _ b: (r: Int, g: Int, b: Int, a: Int), _ w: Int, _ h: Int) {
    let places = (UInt64(UInt(bitPattern: from)), UInt64(UInt(bitPattern: to)))
    if Painter.colours([0, places.0, UInt64(fromRow), order(a), order(b), places.1, UInt64(toRow), UInt64(w), UInt64(h), 0, 0]) { return }
    var y = 0
    while y < h {
        var s = from + y * fromRow, t = to + y * toRow, x = 0
        while x < w {
            t[b.r] = s[a.r]
            t[b.g] = s[a.g]
            t[b.b] = s[a.b]
            t[b.a] = s[a.a]
            s += 4
            t += 4
            x += 1
        }
        y += 1
    }
}
/// Red, green, blue and what covers, a byte each and no room after a row; nil for a kind that isn't read here.
@_spi(Modules) public func _colours(_ b: CVPixelBuffer) -> Data? {
    if let (d, _) = _lit(b) { return d }
    guard let p = places(CVPixelBufferGetPixelFormatType(b)), let at = CVPixelBufferGetBaseAddress(b)?.assumingMemoryBound(to: UInt8.self) else { return nil }
    let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b), row = CVPixelBufferGetBytesPerRow(b)
    var out = Data(count: w * h * 4)
    out.withUnsafeMutableBytes { o in
        let o = o.bindMemory(to: UInt8.self)
        _turned(at, row, p, o.baseAddress!, w * 4, (0, 1, 2, 3), w, h)
    }
    return out
}
/// Puts those into a frame of as many px, and says whether it is of a kind that they can be put in.
@_spi(Modules) public func _put(_ d: Data, in b: CVPixelBuffer) -> Bool {
    let kind = CVPixelBufferGetPixelFormatType(b), w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b)
    if let p = places(kind) {
        guard let at = CVPixelBufferGetBaseAddress(b)?.assumingMemoryBound(to: UInt8.self) else { return false }
        let row = CVPixelBufferGetBytesPerRow(b)
        d.withUnsafeBytes { o in _turned(o.baseAddress!.assumingMemoryBound(to: UInt8.self), w * 4, (0, 1, 2, 3), at, row, p, w, h) }
        return true
    }
    let full = kind == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
    guard full || kind == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, let ys = CVPixelBufferGetBaseAddressOfPlane(b, 0)?.assumingMemoryBound(to: UInt8.self), let cs = CVPixelBufferGetBaseAddressOfPlane(b, 1)?.assumingMemoryBound(to: UInt8.self) else { return false }
    let yRow = CVPixelBufferGetBytesPerRowOfPlane(b, 0), cRow = CVPixelBufferGetBytesPerRowOfPlane(b, 1), (r, g) = weights(CVBufferCopyAttachment(b, kCVImageBufferYCbCrMatrixKey, nil) as? String), bl = 1 - r - g
    let up: Float = full ? 1 : 219 / 255, low: Float = full ? 0 : 16, far: Float = full ? 1 : 224 / 255
    func byte(_ v: Float) -> UInt8 { UInt8(max(0, min(255, v)) + 0.5) }
    if d.withUnsafeBytes({ quickly(full ? 4 : 3, b, UInt(bitPattern: $0.baseAddress!), r, g) }) { return true }
    let of = UnsafeMutablePointer<Float>.allocate(capacity: 3 * 256)
    defer { of.deallocate() }
    for i in 0..<256 { (of[i], of[256 + i], of[512 + i]) = (r * Float(i), g * Float(i), bl * Float(i)) }
    d.withUnsafeBytes { o in
        let o = o.baseAddress!.assumingMemoryBound(to: UInt8.self)
        var s = o, y = 0
        while y < h {
            let t = ys + y * yRow
            var x = 0
            while x < w {
                let l = low + 0.5 + (of[Int(s[0])] + of[256 + Int(s[1])] + of[512 + Int(s[2])]) * up
                t[x] = l >= 255 ? 255 : UInt8(l)
                s += 4
                x += 1
            }
            y += 1
        }
        // Four px have one colour, or what there is of them at an edge.
        let blues = far / (2 * (1 - bl)), reds = far / (2 * (1 - r))
        y = 0
        while y < h {
            let t = cs + y / 2 * cRow, below = y + 1 < h ? w * 4 : 0
            var x = 0
            while x < w {
                let a = o + (y * w + x) * 4, b = a + (x + 1 < w ? 4 : 0), c = a + below, e = b + below
                let red = Float(Int(a[0]) + Int(b[0]) + Int(c[0]) + Int(e[0])) / 4, green = Float(Int(a[1]) + Int(b[1]) + Int(c[1]) + Int(e[1])) / 4
                let blue = Float(Int(a[2]) + Int(b[2]) + Int(c[2]) + Int(e[2])) / 4, l = r * red + g * green + bl * blue
                (t[x], t[x + 1]) = (byte(128 + (blue - l) * blues), byte(128 + (red - l) * reds))
                x += 2
            }
            y += 2
        }
    }
    return true
}
/// From a frame to another of as many px, if that can be done at once; nothing is done where it can't.
@_spi(Modules) public func _pass(_ a: CVPixelBuffer, _ b: CVPixelBuffer) -> Bool {
    let kind = CVPixelBufferGetPixelFormatType(b), w = CVPixelBufferGetWidth(a), h = CVPixelBufferGetHeight(a), row = CVPixelBufferGetBytesPerRow(a)
    guard w == CVPixelBufferGetWidth(b), h == CVPixelBufferGetHeight(b), let p = places(CVPixelBufferGetPixelFormatType(a)), let at = CVPixelBufferGetBaseAddress(a) else { return false }
    if let q = places(kind) {
        guard let to = CVPixelBufferGetBaseAddress(b) else { return false }
        _turned(at.assumingMemoryBound(to: UInt8.self), row, p, to.assumingMemoryBound(to: UInt8.self), CVPixelBufferGetBytesPerRow(b), q, w, h)
        return true
    }
    let full = kind == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
    guard full || kind == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, CVPixelBufferGetBaseAddressOfPlane(b, 0) != nil, CVPixelBufferGetBaseAddressOfPlane(b, 1) != nil else { return false }
    let (r, g) = weights(CVBufferCopyAttachment(b, kCVImageBufferYCbCrMatrixKey, nil) as? String)
    return quickly(full ? 4 : 3, b, UInt(bitPattern: at), r, g, row: row, p)
}
