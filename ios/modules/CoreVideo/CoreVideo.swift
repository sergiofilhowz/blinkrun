@_exported import CoreGraphics
@_spi(Modules) import IOSurface

// Pictures of video, in real memory: one plane of px, or one for light and others for colour. `Formats.swift` has how px lie.

public typealias CVReturn = Int32
public typealias CVOptionFlags = UInt64
public typealias OSType = UInt32
@_foreign public struct CVPixelBufferLockFlags: OptionSet, Sendable { public let rawValue: CVOptionFlags; public init(rawValue: CVOptionFlags) { self.rawValue = rawValue }; public static let readOnly = Self(rawValue: 1) }
@_foreign public enum CVAttachmentMode: UInt32, Sendable { case shouldNotPropagate, shouldPropagate }

public class CVBuffer: NSObject, _CFKind, @unchecked Sendable {
    fileprivate var said: [NSString: (Any, CVAttachmentMode)] = [:]
    @_spi(Modules) public override init() {}
    public var _cfType: CFTypeID { 290 }
}
public typealias CVImageBuffer = CVBuffer
public typealias CVPixelBuffer = CVBuffer

// MARK: Words pinned to it

public func CVBufferSetAttachment(_ b: CVBuffer, _ k: CFString, _ v: CFTypeRef, _ m: CVAttachmentMode) { b.said[k] = (v, m) }
public func CVBufferSetAttachments(_ b: CVBuffer, _ all: CFDictionary, _ m: CVAttachmentMode) { for (k, v) in all { b.said[k as! NSString] = (v, m) } }
public func CVBufferCopyAttachment(_ b: CVBuffer, _ k: CFString, _ m: UnsafeMutablePointer<CVAttachmentMode>?) -> CFTypeRef? { guard let (v, way) = b.said[k] else { return nil }; m?.pointee = way; return v as CFTypeRef }
public func CVBufferGetAttachment(_ b: CVBuffer, _ k: CFString, _ m: UnsafeMutablePointer<CVAttachmentMode>?) -> Unmanaged<CFTypeRef>? { CVBufferCopyAttachment(b, k, m).map { .passUnretained($0) } }
public func CVBufferCopyAttachments(_ b: CVBuffer, _ m: CVAttachmentMode) -> CFDictionary? { let all = b.said.filter { $0.value.1 == m }.mapValues(\.0); return all.isEmpty ? nil : all as CFDictionary }
public func CVBufferGetAttachments(_ b: CVBuffer, _ m: CVAttachmentMode) -> CFDictionary? { CVBufferCopyAttachments(b, m) }
public func CVBufferHasAttachment(_ b: CVBuffer, _ k: CFString) -> Bool { b.said[k] != nil }
public func CVBufferRemoveAttachment(_ b: CVBuffer, _ k: CFString) { b.said[k] = nil }
public func CVBufferRemoveAllAttachments(_ b: CVBuffer) { b.said = [:] }
public func CVBufferPropagateAttachments(_ from: CVBuffer, _ to: CVBuffer) { for (k, v) in from.said where v.1 == .shouldPropagate { to.said[k] = v } }

// MARK: Px

/// Where px lie, for as long as somebody has to do with them
private final class Memory: @unchecked Sendable {
    let at: UnsafeMutableRawPointer, size: Int, gone: (Memory) -> Void
    init(_ at: UnsafeMutableRawPointer, _ size: Int, _ gone: @escaping (Memory) -> Void) { (self.at, self.size, self.gone) = (at, size, gone) }
    static func new(_ n: Int) -> UnsafeMutableRawPointer { let p = UnsafeMutableRawPointer.allocate(byteCount: max(1, n), alignment: 64); p.initializeMemory(as: UInt8.self, repeating: 0, count: max(1, n)); return p }
    deinit { gone(self) }
}
private struct Plane { var at: UnsafeMutableRawPointer, width: Int, height: Int, stride: Int }
private final class Pixels: CVBuffer, @unchecked Sendable {
    let width: Int, height: Int, format: OSType, planes: [Plane], isPlanar: Bool, memory: Memory, asked: [String: Any], more: (left: Int, right: Int, top: Int, bottom: Int), surface: IOSurface?
    init(_ w: Int, _ h: Int, _ f: OSType, _ planes: [Plane], isPlanar: Bool, _ m: Memory, _ asked: [String: Any], more: (Int, Int, Int, Int) = (0, 0, 0, 0), surface s: IOSurface? = nil) {
        (width, height, format, self.planes, self.isPlanar, memory, self.asked, self.more) = (w, h, f, planes, isPlanar, m, asked, more)
        let own = asked[kCVPixelBufferIOSurfacePropertiesKey as String] != nil && planes.allSatisfy { $0.at >= m.at && $0.at < m.at + max(1, m.size) }
        surface = s ?? (own ? IOSurface(m.at, m.size, w, h, planes[0].stride, max(1, planes[0].stride / max(1, planes[0].width)), f, isPlanar ? planes.map { ($0.at, $0.width, $0.height, $0.stride) } : [], keeping: m) : nil)
        super.init()
        if let d = asked[kCVBufferPropagatedAttachmentsKey as String] as? NSDictionary { CVBufferSetAttachments(self, d, .shouldPropagate) }
        if let d = asked[kCVBufferNonPropagatedAttachmentsKey as String] as? NSDictionary { CVBufferSetAttachments(self, d, .shouldNotPropagate) }
    }
    override var _cfType: CFTypeID { CVPixelBufferGetTypeID() }
    /// How much a picture of that kind takes, and where its planes begin in it: rows of sixteen px and more, eight rows at least, and room for what is known of the planes before them
    static func room(_ w: Int, _ h: Int, _ look: PixelLook, _ asked: [String: Any]) -> (planes: [(Int, Int, Int, Int)], size: Int, more: (Int, Int, Int, Int)) {
        func n(_ k: CFString) -> Int { (asked[k as String] as? NSNumber)?.intValue ?? 0 }
        func up(_ n: Int, _ by: Int) -> Int { (n + by - 1) / by * by }
        func both(_ a: Int, _ b: Int) -> Int { var (x, y) = (a, b); while y != 0 { (x, y) = (y, x % y) }; return a / x * b }
        let more = (n(kCVPixelBufferExtendedPixelsLeftKey), n(kCVPixelBufferExtendedPixelsRightKey), n(kCVPixelBufferExtendedPixelsTopKey), n(kCVPixelBufferExtendedPixelsBottomKey)), planar = look.planes.count > 1
        let gap = max(512, n(kCVPixelBufferPlaneAlignmentKey)), wide = up(more.0 + w + more.1, both(16, look.planes[0].wide)), high = more.2 + h + more.3
        var planes: [(Int, Int, Int, Int)] = [], at = planar ? 512 : 0
        for p in look.planes {
            let row = both(both(64, p.bytes), max(1, n(kCVPixelBufferBytesPerRowAlignmentKey))), stride = up((wide / p.across + p.wide - 1) / p.wide * p.bytes, row)
            if planar { at = up(at, gap) }
            planes.append((at + more.2 / p.down * stride + more.0 / p.across / p.wide * p.bytes, (w + p.across - 1) / p.across, (h + p.down - 1) / p.down, stride))
            at += stride * (planar ? (up(high, 8) + p.down - 1) / p.down : high / p.tall)
        }
        return (planes, at, more)
    }
    static func make(_ w: Int, _ h: Int, _ f: OSType, _ asked: [String: Any], memory: ((Int) -> Memory)? = nil) -> Pixels? {
        guard let look = PixelLook.of(f) else { return nil }
        let r = room(w, h, look, asked), m = memory?(r.size) ?? Memory(Memory.new(r.size), r.size) { $0.at.deallocate() }
        return Pixels(w, h, f, r.planes.map { Plane(at: m.at + $0.0, width: $0.1, height: $0.2, stride: $0.3) }, isPlanar: look.planes.count > 1, m, asked, more: r.more)
    }
}
private func of(_ b: CVPixelBuffer) -> Pixels { guard let p = b as? Pixels else { unready("px of a buffer that has none") }; return p }
private func wanted(_ d: CFDictionary?) -> [String: Any] { d as? [String: Any] ?? [:] }
public func CVPixelBufferGetTypeID() -> CFTypeID { 291 }
public func CVPixelBufferCreate(_ allocator: CFAllocator?, _ w: Int, _ h: Int, _ format: OSType, _ attributes: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn {
    guard w > 0, h > 0 else { return w < 0 || h < 0 ? kCVReturnAllocationFailed : kCVReturnInvalidArgument }
    guard w.multipliedReportingOverflow(by: h).overflow == false, w * h < 1 << 32 else { return kCVReturnAllocationFailed }
    guard let look = PixelLook.of(format) else { return kCVReturnInvalidPixelFormat }
    guard !look.whole || w % max(2, look.planes[0].wide) == 0 && h % 2 == 0, let made = Pixels.make(w, h, format, wanted(attributes)) else { return kCVReturnAllocationFailed }
    out.pointee = made
    return kCVReturnSuccess
}
public typealias CVPixelBufferReleaseBytesCallback = (UnsafeMutableRawPointer?, UnsafeRawPointer?) -> Void
public typealias CVPixelBufferReleasePlanarBytesCallback = (UnsafeMutableRawPointer?, UnsafeRawPointer?, Int, Int, UnsafeMutablePointer<UnsafeRawPointer?>?) -> Void
public func CVPixelBufferCreateWithBytes(_ allocator: CFAllocator?, _ w: Int, _ h: Int, _ format: OSType, _ at: UnsafeMutableRawPointer, _ row: Int, _ done: CVPixelBufferReleaseBytesCallback?, _ ref: UnsafeMutableRawPointer?, _ attributes: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn {
    guard w > 0, h > 0 else { return kCVReturnInvalidSize }
    guard let look = PixelLook.of(format), look.planes.count == 1 else { return kCVReturnInvalidPixelFormat }
    out.pointee = Pixels(w, h, format, [Plane(at: at, width: w, height: h, stride: row)], isPlanar: false, Memory(at, row * h) { done?(ref, UnsafeRawPointer($0.at)) }, wanted(attributes).filter { $0.key != kCVPixelBufferIOSurfacePropertiesKey as String })
    return kCVReturnSuccess
}
public func CVPixelBufferCreateWithPlanarBytes(_ allocator: CFAllocator?, _ w: Int, _ h: Int, _ format: OSType, _ data: UnsafeMutableRawPointer?, _ size: Int, _ n: Int, _ at: UnsafeMutablePointer<UnsafeMutableRawPointer?>, _ width: UnsafeMutablePointer<Int>, _ height: UnsafeMutablePointer<Int>, _ row: UnsafeMutablePointer<Int>, _ done: CVPixelBufferReleasePlanarBytesCallback?, _ ref: UnsafeMutableRawPointer?, _ attributes: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn {
    guard w > 0, h > 0 else { return kCVReturnInvalidSize }
    guard let look = PixelLook.of(format), look.planes.count == n else { return kCVReturnInvalidPixelFormat }
    let planes = (0..<n).compactMap { i in at[i].map { Plane(at: $0, width: width[i], height: height[i], stride: row[i]) } }
    guard planes.count == n else { return kCVReturnInvalidArgument }
    let memory = Memory(data ?? planes[0].at, size) { _ in
        var bases = planes.map { UnsafeRawPointer($0.at) as UnsafeRawPointer? }
        bases.withUnsafeMutableBufferPointer { done?(ref, data.map { UnsafeRawPointer($0) }, size, n, $0.baseAddress) }
    }
    out.pointee = Pixels(w, h, format, planes, isPlanar: n > 1, memory, wanted(attributes).filter { $0.key != kCVPixelBufferIOSurfacePropertiesKey as String })
    return kCVReturnSuccess
}
public func CVPixelBufferCreateWithIOSurface(_ allocator: CFAllocator?, _ s: IOSurfaceRef, _ attributes: CFDictionary?, _ out: UnsafeMutablePointer<Unmanaged<CVPixelBuffer>?>) -> CVReturn {
    guard let look = PixelLook.of(s.pixelFormat) else { return kCVReturnInvalidPixelFormat }
    let planes = s.planes.isEmpty ? [Plane(at: s.baseAddress, width: s.width, height: s.height, stride: s.bytesPerRow)] : s.planes.map { Plane(at: $0.0, width: $0.1, height: $0.2, stride: $0.3) }
    guard planes.count == look.planes.count else { return kCVReturnInvalidPixelBufferAttributes }
    out.pointee = .passRetained(Pixels(s.width, s.height, s.pixelFormat, planes, isPlanar: planes.count > 1, Memory(s.baseAddress, s.allocationSize) { _ in withExtendedLifetime(s) {} }, wanted(attributes), surface: s))
    return kCVReturnSuccess
}
@discardableResult public func CVPixelBufferLockBaseAddress(_ b: CVPixelBuffer, _ f: CVPixelBufferLockFlags) -> CVReturn { kCVReturnSuccess }
@discardableResult public func CVPixelBufferUnlockBaseAddress(_ b: CVPixelBuffer, _ f: CVPixelBufferLockFlags) -> CVReturn { kCVReturnSuccess }
public func CVPixelBufferGetWidth(_ b: CVPixelBuffer) -> Int { of(b).width }
public func CVPixelBufferGetHeight(_ b: CVPixelBuffer) -> Int { of(b).height }
public func CVPixelBufferGetPixelFormatType(_ b: CVPixelBuffer) -> OSType { of(b).format }
public func CVPixelBufferGetBaseAddress(_ b: CVPixelBuffer) -> UnsafeMutableRawPointer? { of(b).isPlanar ? of(b).memory.at : of(b).planes[0].at }
/// Of planes it's as if all of it lay in the picture's rows.
public func CVPixelBufferGetBytesPerRow(_ b: CVPixelBuffer) -> Int { let p = of(b); return p.isPlanar ? ((p.memory.size + p.height - 1) / p.height + 3) / 4 * 4 : p.planes[0].stride }
/// What lies around the picture doesn't count, but for the px at the end of its rows.
public func CVPixelBufferGetDataSize(_ b: CVPixelBuffer) -> Int {
    let p = of(b), look = PixelLook.of(p.format)!.planes[0]
    return p.isPlanar ? CVPixelBufferGetBytesPerRow(b) * p.height : p.planes[0].stride * (p.height / look.tall) - p.more.left / look.wide * look.bytes
}
public func CVPixelBufferIsPlanar(_ b: CVPixelBuffer) -> Bool { of(b).isPlanar }
public func CVPixelBufferGetPlaneCount(_ b: CVPixelBuffer) -> Int { of(b).isPlanar ? of(b).planes.count : 0 }
private func plane(_ b: CVPixelBuffer, _ i: Int) -> Plane? { let p = of(b).planes; return p.indices.contains(i) ? p[i] : nil }
public func CVPixelBufferGetBaseAddressOfPlane(_ b: CVPixelBuffer, _ i: Int) -> UnsafeMutableRawPointer? { plane(b, i)?.at }
public func CVPixelBufferGetBytesPerRowOfPlane(_ b: CVPixelBuffer, _ i: Int) -> Int { plane(b, i)?.stride ?? 0 }
public func CVPixelBufferGetWidthOfPlane(_ b: CVPixelBuffer, _ i: Int) -> Int { plane(b, i)?.width ?? 0 }
public func CVPixelBufferGetHeightOfPlane(_ b: CVPixelBuffer, _ i: Int) -> Int { plane(b, i)?.height ?? 0 }
public func CVPixelBufferGetIOSurface(_ b: CVPixelBuffer?) -> Unmanaged<IOSurfaceRef>? { b.flatMap { of($0).surface }.map { .passUnretained($0) } }
public func CVPixelBufferGetExtendedPixels(_ b: CVPixelBuffer, _ left: UnsafeMutablePointer<Int>?, _ right: UnsafeMutablePointer<Int>?, _ top: UnsafeMutablePointer<Int>?, _ bottom: UnsafeMutablePointer<Int>?) { let m = of(b).more; left?.pointee = m.left; right?.pointee = m.right; top?.pointee = m.top; bottom?.pointee = m.bottom }
/// The px around the picture become those of its edge.
public func CVPixelBufferFillExtendedPixels(_ b: CVPixelBuffer) -> CVReturn {
    let p = of(b), m = p.more, look = PixelLook.of(p.format)!
    for (q, l) in zip(p.planes, look.planes) {
        func part(_ n: Int, _ by: Int) -> Int { (n + by - 1) / by }
        let n = l.bytes, blocks = part(q.width, l.wide), (left, right) = (part(m.left, l.across) / l.wide, part(part(m.right, l.across), l.wide)), (top, bottom) = (part(m.top, l.down), part(m.bottom, l.down))
        for y in 0..<q.height {
            let row = q.at + y * q.stride
            for x in 0..<left { (row - (x + 1) * n).copyMemory(from: row, byteCount: n) }
            for x in 0..<right { (row + (blocks + x) * n).copyMemory(from: row + (blocks - 1) * n, byteCount: n) }
        }
        let first = q.at - left * n, last = first + (q.height - 1) * q.stride, wide = (left + blocks + right) * n
        for y in 0..<top { (first - (y + 1) * q.stride).copyMemory(from: first, byteCount: wide) }
        for y in 0..<bottom { (last + (y + 1) * q.stride).copyMemory(from: last, byteCount: wide) }
    }
    return kCVReturnSuccess
}
public func CVPixelBufferCopyCreationAttributes(_ b: CVPixelBuffer) -> CFDictionary {
    let p = of(b)
    return p.asked.merging([kCVPixelBufferWidthKey as String: p.width, kCVPixelBufferHeightKey as String: p.height, kCVPixelBufferPixelFormatTypeKey as String: p.format]) { $1 } as CFDictionary
}

// MARK: What is wanted of a buffer

private func list(_ v: Any?) -> [Int]? { (v as? [NSNumber])?.map(\.intValue) ?? (v as? NSNumber).map { [$0.intValue] } }
/// One wish out of several: the kinds that all of them take, the coarsest steps and the widest margins; nothing where sizes differ.
public func CVPixelBufferCreateResolvedAttributesDictionary(_ allocator: CFAllocator?, _ all: CFArray?, _ out: UnsafeMutablePointer<CFDictionary?>) -> CVReturn {
    var made: [String: Any] = [:]
    let most = Set([kCVPixelBufferBytesPerRowAlignmentKey, kCVPixelBufferPlaneAlignmentKey, kCVPixelBufferExtendedPixelsLeftKey, kCVPixelBufferExtendedPixelsRightKey, kCVPixelBufferExtendedPixelsTopKey, kCVPixelBufferExtendedPixelsBottomKey].map { $0 as String })
    for one in all as? [[String: Any]] ?? [] {
        for (k, v) in one {
            guard let was = made[k] else { made[k] = v; continue }
            if k == kCVPixelBufferPixelFormatTypeKey as String {
                let both = (list(was) ?? []).filter((list(v) ?? []).contains)
                if both.isEmpty { return kCVReturnInvalidPixelBufferAttributes }
                made[k] = both.count == 1 ? both[0] as Any : both
            } else if let a = was as? NSNumber, let b = v as? NSNumber {
                if most.contains(k) { made[k] = max(a.intValue, b.intValue) } else if k == kCVPixelBufferWidthKey as String || k == kCVPixelBufferHeightKey as String { if a != b { return kCVReturnInvalidPixelBufferAttributes } } else if b.boolValue { made[k] = v }
            } else if let a = was as? [String: Any], let b = v as? [String: Any] { made[k] = a.merging(b) { $1 } }
        }
    }
    out.pointee = made as CFDictionary
    return kCVReturnSuccess
}
public func CVPixelBufferIsCompatibleWithAttributes(_ b: CVPixelBuffer, _ attributes: CFDictionary?) -> Bool {
    let p = of(b)
    return wanted(attributes).allSatisfy { k, v in
        let n = (v as? NSNumber)?.intValue ?? 0
        return switch k as CFString {
        case kCVPixelBufferPixelFormatTypeKey: list(v)?.contains(Int(p.format)) ?? true
        case kCVPixelBufferWidthKey: p.width == n
        case kCVPixelBufferHeightKey: p.height == n
        case kCVPixelBufferBytesPerRowAlignmentKey: n == 0 || p.planes.allSatisfy { $0.stride % n == 0 }
        case kCVPixelBufferExtendedPixelsLeftKey: p.more.left >= n
        case kCVPixelBufferExtendedPixelsRightKey: p.more.right >= n
        case kCVPixelBufferExtendedPixelsTopKey: p.more.top >= n
        case kCVPixelBufferExtendedPixelsBottomKey: p.more.bottom >= n
        case kCVPixelBufferIOSurfacePropertiesKey: p.surface != nil
        default: true
        }
    }
}

// MARK: How a picture is meant to be seen

private func number(_ v: Any?) -> CGFloat? { (v as? NSNumber).map { CGFloat($0.doubleValue) } ?? (v as? [NSNumber]).flatMap { $0.count == 2 && $0[1].doubleValue != 0 ? CGFloat($0[0].doubleValue / $0[1].doubleValue) : nil } }
public func CVImageBufferGetEncodedSize(_ b: CVImageBuffer) -> CGSize { CGSize(width: of(b).width, height: of(b).height) }
/// The part that counts, from the lower left: its offsets are from the middle, and down.
public func CVImageBufferGetCleanRect(_ b: CVImageBuffer) -> CGRect {
    let s = CVImageBufferGetEncodedSize(b)
    guard let a = b.said[kCVImageBufferCleanApertureKey]?.0 as? [String: Any], let w = number(a[kCVImageBufferCleanApertureWidthKey as String]), let h = number(a[kCVImageBufferCleanApertureHeightKey as String]) else { return CGRect(origin: .zero, size: s) }
    return CGRect(x: (s.width - w) / 2 + (number(a[kCVImageBufferCleanApertureHorizontalOffsetKey as String]) ?? 0), y: (s.height - h) / 2 - (number(a[kCVImageBufferCleanApertureVerticalOffsetKey as String]) ?? 0), width: w, height: h)
}
public func CVImageBufferGetDisplaySize(_ b: CVImageBuffer) -> CGSize {
    if let d = b.said[kCVImageBufferDisplayDimensionsKey]?.0 as? [String: Any], let w = number(d[kCVImageBufferDisplayWidthKey as String]), let h = number(d[kCVImageBufferDisplayHeightKey as String]) { return CGSize(width: w, height: h) }
    var s = CVImageBufferGetCleanRect(b).size
    if let p = b.said[kCVImageBufferPixelAspectRatioKey]?.0 as? [String: Any], let h = number(p[kCVImageBufferPixelAspectRatioHorizontalSpacingKey as String]), let v = number(p[kCVImageBufferPixelAspectRatioVerticalSpacingKey as String]), h > 0, v > 0 { s.width = (s.width * h / v).rounded() }
    return s
}
public func CVImageBufferIsFlipped(_ b: CVImageBuffer) -> Bool { true }
public func CVImageBufferGetColorSpace(_ b: CVImageBuffer) -> Unmanaged<CGColorSpace>? { (b.said[kCVImageBufferCGColorSpaceKey]?.0).map { .passUnretained($0 as! CGColorSpace) } }
public func CVImageBufferCreateColorSpaceFromAttachments(_ d: CFDictionary) -> Unmanaged<CGColorSpace>? {
    let all = wanted(d)
    if let icc = all[kCVImageBufferICCProfileKey as String] as? Data, let s = CGColorSpace(iccData: icc as CFData) { return .passRetained(s) }
    guard let p = all[kCVImageBufferColorPrimariesKey as String] as? String, let t = all[kCVImageBufferTransferFunctionKey as String] as? String else { return nil }
    let (pq, hlg, srgb, linear) = (t == kCVImageBufferTransferFunction_SMPTE_ST_2084_PQ as String, t == kCVImageBufferTransferFunction_ITU_R_2100_HLG as String, t == kCVImageBufferTransferFunction_sRGB as String, t == kCVImageBufferTransferFunction_Linear as String)
    let name: CFString? = switch p as CFString {
    case kCVImageBufferColorPrimaries_ITU_R_709_2: srgb ? CGColorSpace.sRGB : linear ? CGColorSpace.linearSRGB : pq ? CGColorSpace.itur_709_PQ : hlg ? CGColorSpace.itur_709_HLG : CGColorSpace.itur_709
    case kCVImageBufferColorPrimaries_P3_D65: pq ? CGColorSpace.displayP3_PQ : hlg ? CGColorSpace.displayP3_HLG : linear ? CGColorSpace.linearDisplayP3 : CGColorSpace.displayP3
    case kCVImageBufferColorPrimaries_ITU_R_2020: pq ? CGColorSpace.itur_2100_PQ : hlg ? CGColorSpace.itur_2100_HLG : linear ? CGColorSpace.linearITUR_2020 : CGColorSpace.itur_2020
    case kCVImageBufferColorPrimaries_DCI_P3: CGColorSpace.dcip3
    default: nil
    }
    return name.flatMap { CGColorSpace(name: $0) }.map { .passRetained($0) }
}

/// The numbers that films' own streams have for the same words; 2 is for none that is known.
private func code(_ s: CFString?, _ all: [(CFString, Int32)]) -> Int32 { s.flatMap { s in all.first { $0.0 == s }?.1 } ?? 2 }
private func word(_ n: Int32, _ all: [(CFString, Int32)]) -> Unmanaged<CFString>? { all.first { $0.1 == n }.map { .passUnretained($0.0) } }
private let primaries: [(CFString, Int32)] = [(kCVImageBufferColorPrimaries_ITU_R_709_2, 1), (kCVImageBufferColorPrimaries_EBU_3213, 5), (kCVImageBufferColorPrimaries_SMPTE_C, 6), (kCVImageBufferColorPrimaries_ITU_R_2020, 9), (kCVImageBufferColorPrimaries_DCI_P3, 11), (kCVImageBufferColorPrimaries_P3_D65, 12), (kCVImageBufferColorPrimaries_P22, 22)]
private let transfers: [(CFString, Int32)] = [(kCVImageBufferTransferFunction_ITU_R_709_2, 1), (kCVImageBufferTransferFunction_ITU_R_709_2, 6), (kCVImageBufferTransferFunction_SMPTE_240M_1995, 7), (kCVImageBufferTransferFunction_Linear, 8), (kCVImageBufferTransferFunction_sRGB, 13), (kCVImageBufferTransferFunction_ITU_R_2020, 14), (kCVImageBufferTransferFunction_ITU_R_2020, 15), (kCVImageBufferTransferFunction_SMPTE_ST_2084_PQ, 16), (kCVImageBufferTransferFunction_SMPTE_ST_428_1, 17), (kCVImageBufferTransferFunction_ITU_R_2100_HLG, 18)]
private let matrices: [(CFString, Int32)] = [(kCVImageBufferYCbCrMatrix_ITU_R_709_2, 1), (kCVImageBufferYCbCrMatrix_ITU_R_601_4, 6), (kCVImageBufferYCbCrMatrix_ITU_R_601_4, 5), (kCVImageBufferYCbCrMatrix_SMPTE_240M_1995, 7), (kCVImageBufferYCbCrMatrix_ITU_R_2020, 9)]
public func CVColorPrimariesGetIntegerCodePointForString(_ s: CFString?) -> Int32 { code(s, primaries) }
public func CVColorPrimariesGetStringForIntegerCodePoint(_ n: Int32) -> Unmanaged<CFString>? { word(n, primaries) }
public func CVTransferFunctionGetIntegerCodePointForString(_ s: CFString?) -> Int32 { code(s, transfers) }
public func CVTransferFunctionGetStringForIntegerCodePoint(_ n: Int32) -> Unmanaged<CFString>? { word(n, transfers) }
public func CVYCbCrMatrixGetIntegerCodePointForString(_ s: CFString?) -> Int32 { code(s, matrices) }
public func CVYCbCrMatrixGetStringForIntegerCodePoint(_ n: Int32) -> Unmanaged<CFString>? { word(n, matrices) }

// MARK: Buffers that are used again

/// Memory comes back to it when a buffer goes, and is the next one's.
public final class CVPixelBufferPool: NSObject, _CFKind, @unchecked Sendable {
    public static var typeID: CFTypeID { CVPixelBufferPoolGetTypeID() }
    public var _cfType: CFTypeID { CVPixelBufferPoolGetTypeID() }
    fileprivate let own: CFDictionary?, pixels: CFDictionary, w: Int, h: Int, f: OSType, asked: [String: Any]
    private let lock = NSLock(), least: Int
    private var free: [UnsafeMutableRawPointer] = [], out = 0
    fileprivate init(_ own: CFDictionary?, _ pixels: CFDictionary, _ w: Int, _ h: Int, _ f: OSType) {
        (self.own, self.pixels, self.w, self.h, self.f, asked) = (own, pixels, w, h, f, wanted(pixels))
        least = (wanted(own)[kCVPixelBufferPoolMinimumBufferCountKey as String] as? NSNumber)?.intValue ?? 0
    }
    deinit { for p in free { p.deallocate() } }
    fileprivate func take(_ aux: CFDictionary?, _ to: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn {
        if let most = (wanted(aux)[kCVPixelBufferPoolAllocationThresholdKey as String] as? NSNumber)?.intValue, lock.withLock({ free.isEmpty && out >= most }) { return kCVReturnWouldExceedAllocationThreshold }
        guard let made = Pixels.make(w, h, f, asked, memory: { n in
            let p: UnsafeMutableRawPointer = self.lock.withLock { self.out += 1; return self.free.popLast() } ?? Memory.new(n)
            return Memory(p, n) { [weak self] m in if let self { self.back(m.at) } else { m.at.deallocate() } }
        }) else { return kCVReturnInvalidPixelFormat }
        to.pointee = made
        return kCVReturnSuccess
    }
    /// A few are kept, for the next: as many as are asked for, or as an app has at work at a time.
    private func back(_ p: UnsafeMutableRawPointer) {
        lock.withLock { out -= 1; if free.count < max(least, 3) { free.append(p) } else { p.deallocate() } }
        NotificationCenter.default.post(name: NSNotification.Name(kCVPixelBufferPoolFreeBufferNotification as String), object: self)
    }
    fileprivate func flush() { lock.withLock { for p in free { p.deallocate() }; free = [] } }
}
public func CVPixelBufferPoolGetTypeID() -> CFTypeID { 292 }
public func CVPixelBufferPoolCreate(_ a: CFAllocator?, _ pool: CFDictionary?, _ pixels: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBufferPool?>) -> CVReturn {
    let all = wanted(pixels), (w, h, f) = (list(all[kCVPixelBufferWidthKey as String])?.first ?? 0, list(all[kCVPixelBufferHeightKey as String])?.first ?? 0, list(all[kCVPixelBufferPixelFormatTypeKey as String])?.first ?? 0)
    guard w > 0, h > 0 else { return kCVReturnInvalidSize }
    guard PixelLook.of(OSType(f)) != nil else { return kCVReturnInvalidPixelFormat }
    out.pointee = CVPixelBufferPool(pool, pixels!, w, h, OSType(f))
    return kCVReturnSuccess
}
public func CVPixelBufferPoolGetAttributes(_ p: CVPixelBufferPool) -> CFDictionary? { p.own }
public func CVPixelBufferPoolGetPixelBufferAttributes(_ p: CVPixelBufferPool) -> CFDictionary? { p.pixels }
public func CVPixelBufferPoolCreatePixelBuffer(_ a: CFAllocator?, _ p: CVPixelBufferPool, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn { p.take(nil, out) }
public func CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(_ a: CFAllocator?, _ p: CVPixelBufferPool, _ aux: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn { p.take(aux, out) }
public struct CVPixelBufferPoolFlushFlags: OptionSet, Sendable { public let rawValue: CVOptionFlags; public init(rawValue: CVOptionFlags) { self.rawValue = rawValue }; public static var excessBuffers: Self { Self(rawValue: 1) } }
public func CVPixelBufferPoolFlush(_ p: CVPixelBufferPool, _ f: CVPixelBufferPoolFlushFlags) { p.flush() }
