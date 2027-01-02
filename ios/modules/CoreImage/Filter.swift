import CoreGraphics
import IOSurface
@_spi(Modules) import Metal

/// What a filter takes, as the table says it.
struct Taken {
    let key: String, kind: Character, rest: Substring
    init(_ s: Substring) { let i = s.firstIndex(of: ":")!, k = s.index(after: i); (key, kind, rest) = ("input" + s[..<i], s[k], s[s.index(after: k)...]) }
    var isNumber: Bool { "SDAIBTNU".contains(kind) }
    private var numbers: [NSNumber?] { rest.split(separator: ",", omittingEmptySubsequences: false).map { Double($0).map { NSNumber(value: $0) } } }
    var usual: Any? {
        if rest.isEmpty { return kind == "J" ? NSValue(cgAffineTransform: .identity) : nil }
        if isNumber { return numbers[0] }
        return "CQ".contains(kind) ? CIColor(string: String(rest)) : kind == "W" ? String(rest) : CIVector(string: String(rest))
    }
    /// As `attributes` has it, without the words that Apple explains it in.
    var says: [String: Any] {
        let c = switch kind { case "M", "G": "CIImage"; case "P", "R", "O", "V", "Z": "CIVector"; case "C", "Q": "CIColor"; case "X": "NSData"; case "W": "NSString"; case "J": "NSValue"; case "K": "NSObject"; default: "NSNumber" }
        var d: [String: Any] = [kCIAttributeClass: c, kCIAttributeDisplayName: key.dropFirst(5).reduce("") { $0 + ($1.isUppercase && !$0.isEmpty && !($0.last!.isUppercase) || $1.isNumber && !($0.last!.isNumber) ? " " : "") + String($1) }.replacingOccurrences(of: " Of ", with: " of ")]
        let t: [Character: String] = ["M": "Image", "G": "Gradient", "S": "Scalar", "D": "Distance", "A": "Angle", "I": "Integer", "B": "Boolean", "T": "Time", "N": "Count", "P": "Position", "R": "Rectangle", "O": "Offset", "C": "Color", "Q": "OpaqueColor", "Z": "Position3", "J": "Transform"]
        if let t = t[kind] { d[kCIAttributeType] = "CIAttributeType" + t }
        if let u = usual { d[kCIAttributeDefault] = u; if kind == "J" { d[kCIAttributeIdentity] = u } }
        if isNumber { for (k, v) in zip([kCIAttributeDefault, kCIAttributeMin, kCIAttributeMax, kCIAttributeSliderMin, kCIAttributeSliderMax, kCIAttributeIdentity], numbers) { if let v { d[k] = v } } }
        return d
    }
}

/// A filter by name; an app may have classes of its own that say what comes out.
open class CIFilter: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    /// Without the `CI`; empty for one of an app.
    private(set) var built = ""
    private var held: [String: Any] = [:], line: [Substring] = []
    private lazy var takes: [Taken] = line.count > 2 ? line[2].split(separator: ";").map(Taken.init) : []
    public override init() { super.init(); name = String(describing: type(of: self)) }
    required convenience init(built n: String) {
        self.init()
        (built, name) = (n, "CI" + n)
        line = filterTable[Substring(n)]?.split(separator: "|", omittingEmptySubsequences: false) ?? []
        for t in takes { held[t.key] = t.usual }
    }
    public convenience init?(name: String) { self.init(name: name, parameters: nil) }
    public convenience init?(name: String, parameters: [String: Any]?) {
        if name.hasPrefix("CI"), filterTable[name.dropFirst(2)] != nil { self.init(built: String(name.dropFirst(2))) } else if let m = CIFilter.makers[name], let f = m.filter(withName: name) { self.init(other: f) } else { return nil }
        for (k, v) in parameters ?? [:] { setValue(v, forKey: k) }
    }
    public convenience init?(name: String, withInputParameters p: [String: Any]?) { self.init(name: name, parameters: p) }
    private var other: CIFilter?
    private convenience init(other f: CIFilter) { self.init(); (other, name) = (f, f.name) }
    public required convenience init?(coder: NSCoder) { self.init(name: coder.decodeObject(forKey: "name") as? String ?? "") }
    open func encode(with coder: NSCoder) { coder.encode(name, forKey: "name") }
    public class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any {
        let f = type(of: self).init()
        (f.built, f.line, f.held, f.other, f.name) = (built, line, held, other, name)
        if built.isEmpty { for k in inputKeys { f.setValue(value(forKey: k), forKey: k) } }
        return f
    }
    public var name = ""
    public var isEnabled = true
    open func setDefaults() { for t in takes { held[t.key] = t.usual } }
    open var inputKeys: [String] { other?.inputKeys ?? (built.isEmpty ? Mirror(reflecting: self).children.compactMap { $0.label?.hasPrefix("input") == true ? $0.label : nil } : takes.map(\.key)) }
    private var isCode: Bool { built.hasSuffix("CodeGenerator") || built.hasSuffix("BarcodeGenerator") }
    open var outputKeys: [String] { isCode ? ["outputImage", "outputCGImage"] : ["outputImage"] }
    open var attributes: [String: Any] {
        guard !built.isEmpty else { return [kCIAttributeFilterName: name, kCIAttributeFilterDisplayName: name] }
        var d: [String: Any] = [kCIAttributeFilterName: name, kCIAttributeFilterDisplayName: String(line[0]), kCIAttributeFilterCategories: line[1].utf8.map { "CICategory" + filterKinds[Int($0) - 97] } as NSArray]
        for t in takes { d[t.key] = t.says }
        return d
    }
    subscript(k: String) -> Any? {
        get { held[k] }
        set { if let v = newValue, !(v is NSNull) { held[k] = v } else { held[k] = nil } }
    }
    private func takes(_ k: String) -> Bool { !built.isEmpty && takes.contains { $0.key == k } }
    open override func setValue(_ v: Any?, forKey k: String) { if let other { other.setValue(v, forKey: k) } else if takes(k) { self[k] = v } else { super.setValue(v, forKey: k) } }
    open override func value(forKey k: String) -> Any? { if let other { return other.value(forKey: k) }; if takes(k) { return held[k] }; return k == "outputImage" ? outputImage : k == "outputCGImage" && isCode ? outputImage.flatMap { CIContext().createCGImage($0, from: $0.extent) } : super.value(forKey: k) }

    /// What is of a kind that isn't known here must not pass for what it isn't: two pictures that differ would look alike to who compares them.
    private func wrong<T>(_ k: String) -> T { unready("\(held[k].map { "\(type(of: $0))" } ?? "nothing") for the \(k) of \(name)") }
    func number(_ k: String) -> Double { held[k] == nil ? 0 : CoreGraphics.number(held[k]) ?? (held[k] as? Bool).map { $0 ? 1 : 0 } ?? wrong(k) }
    /// A room and a point may be given as such.
    func vector(_ k: String) -> CIVector {
        switch held[k] {
        case nil: CIVector(x: 0, y: 0)
        case let v as CIVector: v
        case let r as CGRect: CIVector(cgRect: r)
        case let p as CGPoint: CIVector(cgPoint: p)
        default: wrong(k)
        }
    }
    func color(_ k: String) -> CIColor { held[k].map { $0 as? CIColor ?? wrong(k) } ?? .clear }
    func turn(_ k: String) -> CGAffineTransform { held[k].map { ($0 as? NSValue)?.cgAffineTransformValue ?? $0 as? CGAffineTransform ?? wrong(k) } ?? .identity }
    func picture(_ k: String) -> CIImage { held[k].map { $0 as? CIImage ?? wrong(k) } ?? CIImage() }
    func space(_ k: String) -> CGColorSpace? { (held[k] as AnyObject?) as? CGColorSpace }

    open var outputImage: CIImage? {
        if let other { return other.outputImage }
        guard !built.isEmpty else { return nil }
        // Who lacks a picture that it can't do without makes none.
        for t in takes where t.kind == "M" && held[t.key] == nil && !CIFilter.spared.contains(built + t.key) { return nil }
        guard let m = makes[built] else { unready("the filter \(name) of Core Image") }
        return m(Given(f: self))
    }
    private static let spared: Set<String> = ["BlendWithMaskinputBackgroundImage", "BlendWithAlphaMaskinputBackgroundImage", "BlendWithRedMaskinputBackgroundImage", "BlendWithBlueMaskinputBackgroundImage"]
    open func apply(_ k: CIKernel, arguments: [Any]?, options: [String: Any]?) -> CIImage? { unready("kernels of Core Image") }

    public class func filterNames(inCategory c: String?) -> [String] { c.map { [$0] }.map { filterNames(inCategories: $0) } ?? filterNames(inCategories: nil) }
    public class func filterNames(inCategories c: [String]?) -> [String] {
        let want = (c ?? []).map { k in filterKinds.firstIndex { "CICategory" + $0 == k }.map { Character(UnicodeScalar(UInt8(97 + $0))) } ?? "?" }
        return (filterTable.filter { _, l in let of = l.split(separator: "|", omittingEmptySubsequences: false)[1]; return want.allSatisfy(of.contains) }.map { "CI" + $0.key } + makers.keys.filter { _ in want.isEmpty }).sorted()
    }
    public class func localizedName(forFilterName n: String) -> String? { filterTable[n.dropFirst(2)]?.split(separator: "|").first.map(String.init) }
    public class func localizedName(forCategory c: String) -> String { c.replacingOccurrences(of: "CICategory", with: "").reduce("") { $0 + ($1.isUppercase && !$0.isEmpty ? " " : "") + String($1) } }
    public class func localizedDescription(forFilterName n: String) -> String? { nil }
    public class func localizedReferenceDocumentation(forFilterName n: String) -> URL? { nil }
    fileprivate nonisolated(unsafe) static var makers: [String: CIFilterConstructor] = [:]
    public class func registerName(_ n: String, constructor: CIFilterConstructor, classAttributes: [String: Any] = [:]) { makers[n] = constructor }
    public static func == (a: CIFilter, b: CIFilter) -> Bool { a === b }
}
public protocol CIFilterConstructor { func filter(withName name: String) -> CIFilter? }

// What can't be done here says so where it is asked for.

open class CIKernel: NSObject, @unchecked Sendable {
    public convenience init(functionName: String, fromMetalLibraryData: Data) throws { unready("kernels of Core Image, which are programs for a graphics processor") }
    public convenience init(functionName: String, fromMetalLibraryData: Data, outputPixelFormat: CIFormat) throws { unready("kernels of Core Image, which are programs for a graphics processor") }
    public convenience init?(source: String) { unready("kernels of Core Image, which are programs for a graphics processor") }
    public class func kernels(withMetalString: String) throws -> [CIKernel] { unready("kernels of Core Image, which are programs for a graphics processor") }
    public var name: String { "" }
    open func apply(extent: CGRect, roiCallback: @escaping (Int32, CGRect) -> CGRect, arguments: [Any]?) -> CIImage? { nil }
}
public class CIColorKernel: CIKernel, @unchecked Sendable { public func apply(extent: CGRect, arguments: [Any]?) -> CIImage? { nil } }
/// Those that are there already mix as the filters of their names do.
public final class CIBlendKernel: CIColorKernel, @unchecked Sendable {
    private var filter = "", mixing: ((Four, Four) -> Four)?
    private convenience init(_ f: String) { self.init(); filter = f }
    private convenience init(_ f: @escaping (Four, Four) -> Four) { self.init(); mixing = f }
    public override var name: String { filter }
    public func apply(foreground s: CIImage, background b: CIImage) -> CIImage? { mixing.map { s.joined(b, $0) } ?? s.applyingFilter("CI" + filter, parameters: [kCIInputBackgroundImageKey: b]) }
    public func apply(foreground s: CIImage, background b: CIImage, colorSpace: CGColorSpace) -> CIImage? {
        guard let s = s.matchedFromWorkingSpace(to: colorSpace), let b = b.matchedFromWorkingSpace(to: colorSpace) else { return nil }
        return apply(foreground: s, background: b)?.matchedToWorkingSpace(from: colorSpace)
    }
    public class var componentAdd: CIBlendKernel { .init("AdditionCompositing") }
    public class var componentMin: CIBlendKernel { .init("MinimumCompositing") }
    public class var componentMax: CIBlendKernel { .init("MaximumCompositing") }
    public class var componentMultiply: CIBlendKernel { .init("MultiplyCompositing") }
    public class var clear: CIBlendKernel { .init { _, _ in Four() } }
    public class var source: CIBlendKernel { .init { s, _ in s } }
    public class var destination: CIBlendKernel { .init { _, b in b } }
    public class var sourceOver: CIBlendKernel { .init("SourceOverCompositing") }
    public class var destinationOver: CIBlendKernel { .init { s, b in b + s * (1 - b.w) } }
    public class var sourceIn: CIBlendKernel { .init("SourceInCompositing") }
    public class var destinationIn: CIBlendKernel { .init { s, b in b * s.w } }
    public class var sourceOut: CIBlendKernel { .init("SourceOutCompositing") }
    public class var destinationOut: CIBlendKernel { .init { s, b in b * (1 - s.w) } }
    public class var sourceAtop: CIBlendKernel { .init("SourceAtopCompositing") }
    public class var destinationAtop: CIBlendKernel { .init { s, b in b * s.w + s * (1 - b.w) } }
    public class var exclusiveOr: CIBlendKernel { .init { s, b in s * (1 - b.w) + b * (1 - s.w) } }
    public class var multiply: CIBlendKernel { .init("MultiplyBlendMode") }
    public class var screen: CIBlendKernel { .init("ScreenBlendMode") }
    public class var overlay: CIBlendKernel { .init("OverlayBlendMode") }
    public class var darken: CIBlendKernel { .init("DarkenBlendMode") }
    public class var lighten: CIBlendKernel { .init("LightenBlendMode") }
    public class var colorDodge: CIBlendKernel { .init("ColorDodgeBlendMode") }
    public class var colorBurn: CIBlendKernel { .init("ColorBurnBlendMode") }
    public class var hardLight: CIBlendKernel { .init("HardLightBlendMode") }
    public class var softLight: CIBlendKernel { .init("SoftLightBlendMode") }
    public class var difference: CIBlendKernel { .init("DifferenceBlendMode") }
    public class var exclusion: CIBlendKernel { .init("ExclusionBlendMode") }
    public class var hue: CIBlendKernel { .init("HueBlendMode") }
    public class var saturation: CIBlendKernel { .init("SaturationBlendMode") }
    public class var color: CIBlendKernel { .init("ColorBlendMode") }
    public class var luminosity: CIBlendKernel { .init("LuminosityBlendMode") }
    public class var subtract: CIBlendKernel { .init("SubtractBlendMode") }
    public class var divide: CIBlendKernel { .init("DivideBlendMode") }
    public class var linearBurn: CIBlendKernel { .init("LinearBurnBlendMode") }
    public class var linearDodge: CIBlendKernel { .init("LinearDodgeBlendMode") }
    public class var vividLight: CIBlendKernel { .init("VividLightBlendMode") }
    public class var linearLight: CIBlendKernel { .init("LinearLightBlendMode") }
    public class var pinLight: CIBlendKernel { .init("PinLightBlendMode") }
    /// All or nothing of each of the three, by which side of 1 both of them come to together.
    public class var hardMix: CIBlendKernel { .init(mixed { s, b in Four(s.x + b.x < 1 ? 0 : 1, s.y + b.y < 1 ? 0 : 1, s.z + b.z < 1 ? 0 : 1, 1) }) }
    /// One of the two as a whole.
    public class var darkerColor: CIBlendKernel { .init(mixed { lightness($0) < lightness($1) ? $0 : $1 }) }
    public class var lighterColor: CIBlendKernel { .init(mixed { lightness($0) > lightness($1) ? $0 : $1 }) }
    /// Where both cover, what `f` makes of their colours; elsewhere each by itself.
    private static func mixed(_ f: @escaping (Four, Four) -> Four) -> (Four, Four) -> Four { { s, b in var m = f(straight(s), straight(b)) * (s.w * b.w); m.w = s.w * b.w; return m + s * (1 - b.w) + b * (1 - s.w) } }
}
public class CIWarpKernel: CIKernel, @unchecked Sendable { public func apply(extent: CGRect, roiCallback: @escaping (Int32, CGRect) -> CGRect, image: CIImage, arguments: [Any]?) -> CIImage? { nil } }

/// What a step that an app makes by itself is given, and where it puts what it makes.
public protocol CIImageProcessorInput: AnyObject {
    var region: CGRect { get }
    var bytesPerRow: Int { get }
    var format: CIFormat { get }
    var baseAddress: UnsafeRawPointer { get }
    var surface: IOSurfaceRef { get }
    /// The same for the same px.
    var digest: UInt64 { get }
    /// Which part this is of those that `roiTileArray` asked for.
    var roiTileIndex: Int { get }
    var roiTileCount: Int { get }
    var pixelBuffer: CVPixelBuffer? { get }
    var metalTexture: (any MTLTexture)? { get }
}
public protocol CIImageProcessorOutput: AnyObject {
    var region: CGRect { get }
    var bytesPerRow: Int { get }
    var format: CIFormat { get }
    var baseAddress: UnsafeMutableRawPointer { get }
    var surface: IOSurfaceRef { get }
    var digest: UInt64 { get }
    var pixelBuffer: CVPixelBuffer? { get }
    var metalTexture: (any MTLTexture)? { get }
    var metalCommandBuffer: (any MTLCommandBuffer)? { get }
}
private class Memory {
    let region: CGRect, bytesPerRow: Int, format: CIFormat, room: UnsafeMutableRawPointer
    init(_ b: Box, _ f: CIFormat) { (region, format, bytesPerRow) = (b.rect, f, b.width * Memory.size(f)); room = .allocate(byteCount: max(1, bytesPerRow * b.height), alignment: 16); room.initializeMemory(as: UInt8.self, repeating: 0, count: max(1, bytesPerRow * b.height)) }
    deinit { room.deallocate() }
    static func size(_ f: CIFormat) -> Int { switch f { case .RGBAf: 16; case .RGBAh: 8; case .RGBA8, .BGRA8: 4; default: unready("px of the format \(f.rawValue) in a step that an app makes by itself") } }
    var pixelBuffer: CVPixelBuffer? { nil }
    var surface: IOSurfaceRef { unready("px of Core Image as a surface") }
    var digest: UInt64 { var n: UInt64 = 0xCBF2_9CE4_8422_2325; for b in UnsafeRawBufferPointer(start: room, count: bytesPerRow * Int(region.height)) { n = (n ^ UInt64(b)) &* 0x100_0000_01B3 }; return n }
    /// The same memory, for who works on it by Metal.
    private(set) lazy var metalTexture: (any MTLTexture)? = MetalPicture(format == .RGBAf ? .rgba32Float : format == .RGBAh ? .rgba16Float : format == .BGRA8 ? .bgra8Unorm : .rgba8Unorm, Int(region.width), Int(region.height), room: room, bytesPerRow: bytesPerRow)
    var count: Int { Int(region.width) * Int(region.height) }
    /// The px of a place, counted in rows from the top down.
    subscript(i: Int) -> Four {
        get {
            let at = room + i * Memory.size(format)
            if format == .RGBAf { return at.loadUnaligned(as: Four.self) }
            if format == .RGBAh { let p = at.assumingMemoryBound(to: Float16.self); return Four(Float(p[0]), Float(p[1]), Float(p[2]), Float(p[3])) }
            let p = at.assumingMemoryBound(to: UInt8.self), v = Four(Float(p[0]), Float(p[1]), Float(p[2]), Float(p[3])) / 255
            return format == .BGRA8 ? Four(v.z, v.y, v.x, v.w) : v
        }
        set(c) {
            let at = room + i * Memory.size(format)
            if format == .RGBAf { at.storeBytes(of: c, as: Four.self); return }
            if format == .RGBAh { let p = at.assumingMemoryBound(to: Float16.self); (p[0], p[1], p[2], p[3]) = (Float16(c.x), Float16(c.y), Float16(c.z), Float16(c.w)); return }
            let p = at.assumingMemoryBound(to: UInt8.self), v = pointwiseMin(Four(repeating: 255), pointwiseMax(Four(), (c * 255).rounded(.toNearestOrAwayFromZero))), (r, b) = format == .BGRA8 ? (2, 0) : (0, 2)
            (p[r], p[1], p[b], p[3]) = (UInt8(v.x), UInt8(v.y), UInt8(v.z), UInt8(v.w))
        }
    }
}
private final class Input: Memory, CIImageProcessorInput { let roiTileIndex = 0, roiTileCount = 1; var baseAddress: UnsafeRawPointer { UnsafeRawPointer(room) } }
private final class Output: Memory, CIImageProcessorOutput { var baseAddress: UnsafeMutableRawPointer { room }; let work = MetalWork(); var metalCommandBuffer: (any MTLCommandBuffer)? { work } }
open class CIImageProcessorKernel: NSObject {
    open class func process(with inputs: [any CIImageProcessorInput]?, arguments: [String: Any]?, output: any CIImageProcessorOutput) throws {}
    open class func roi(forInput i: Int32, arguments: [String: Any]?, outputRect: CGRect) -> CGRect { outputRect }
    open class func roiTileArray(forInput i: Int32, arguments: [String: Any]?, outputRect r: CGRect) -> [CIVector] { [CIVector(cgRect: roi(forInput: i, arguments: arguments, outputRect: r))] }
    open class func outputFormat(at i: Int32, arguments: [String: Any]?) -> CIFormat { outputFormat }
    open class func process(with inputs: [any CIImageProcessorInput]?, arguments: [String: Any]?, outputs: [any CIImageProcessorOutput]) throws {}
    open class func apply(withExtents all: [CIVector], inputs: [CIImage]?, arguments: [String: Any]?) throws -> [CIImage] { unready("a step of an app in Core Image that makes several pictures at once") }
    open class func apply(tiledExtent all: [CIVector], inputs: [CIImage]?, arguments: [String: Any]?) throws -> CIImage { unready("a step of an app in Core Image that is done in parts of its own") }
    open class func formatForInput(at i: Int32) -> CIFormat { .RGBAh }
    open class var outputFormat: CIFormat { .RGBAh }
    open class var outputIsOpaque: Bool { false }
    open class var synchronizeInputs: Bool { true }
    open class func apply(withExtent r: CGRect, inputs: [CIImage]?, arguments: [String: Any]?) throws -> CIImage {
        let all = inputs ?? [], out = Box(r)
        return CIImage(out, all) { b, k in
            let given = all.enumerated().map { i, one in
                let want = Box(roi(forInput: Int32(i), arguments: arguments, outputRect: b.rect)), p = k.paint(one, want), m = Input(want, formatForInput(at: Int32(i)))
                for at in 0..<m.count { m[at] = p.row(want.y1 - 1 - at / want.width)[at % want.width] }
                return m
            }
            let o = Output(b, outputFormat), p = Piece(b)
            try? process(with: given, arguments: arguments, output: o)
            o.work.commit()
            for at in 0..<o.count { var c = o[at]; if outputIsOpaque { c.w = 1 }; p.row(b.y1 - 1 - at / b.width)[at % b.width] = c }
            return p
        }
    }
}

public let CIDetectorTypeFace = "CIDetectorTypeFace", CIDetectorTypeRectangle = "CIDetectorTypeRectangle", CIDetectorTypeQRCode = "CIDetectorTypeQRCode", CIDetectorTypeText = "CIDetectorTypeText"
public let CIDetectorAccuracy = "CIDetectorAccuracy", CIDetectorAccuracyLow = "CIDetectorAccuracyLow", CIDetectorAccuracyHigh = "CIDetectorAccuracyHigh", CIDetectorTracking = "CIDetectorTracking", CIDetectorMinFeatureSize = "CIDetectorMinFeatureSize", CIDetectorSmile = "CIDetectorSmile", CIDetectorEyeBlink = "CIDetectorEyeBlink", CIDetectorImageOrientation = "CIDetectorImageOrientation", CIDetectorAspectRatio = "CIDetectorAspectRatio", CIDetectorFocalLength = "CIDetectorFocalLength", CIDetectorMaxFeatureCount = "CIDetectorMaxFeatureCount", CIDetectorNumberOfAngles = "CIDetectorNumberOfAngles", CIDetectorReturnSubFeatures = "CIDetectorReturnSubFeatures"
open class CIFeature: NSObject, @unchecked Sendable { public let type: String, bounds: CGRect; init(_ t: String, _ b: CGRect) { (type, bounds) = (t, b) } }
public class CIFaceFeature: CIFeature, @unchecked Sendable {
    public var hasLeftEyePosition: Bool { false }
    public var leftEyePosition: CGPoint { .zero }
    public var hasRightEyePosition: Bool { false }
    public var rightEyePosition: CGPoint { .zero }
    public var hasMouthPosition: Bool { false }
    public var mouthPosition: CGPoint { .zero }
    public var hasTrackingID: Bool { false }
    public var trackingID: Int32 { 0 }
    public var hasTrackingFrameCount: Bool { false }
    public var trackingFrameCount: Int32 { 0 }
    public var hasFaceAngle: Bool { false }
    public var faceAngle: Float { 0 }
    public var hasSmile: Bool { false }
    public var leftEyeClosed: Bool { false }
    public var rightEyeClosed: Bool { false }
}
public class CIQRCodeFeature: CIFeature, @unchecked Sendable {
    public var messageString: String? { nil }
    public var symbolDescriptor: CIQRCodeDescriptor? { nil }
    public var topLeft: CGPoint { .zero }
    public var topRight: CGPoint { .zero }
    public var bottomLeft: CGPoint { .zero }
    public var bottomRight: CGPoint { .zero }
}
public class CIRectangleFeature: CIFeature, @unchecked Sendable {
    public var topLeft: CGPoint { .zero }
    public var topRight: CGPoint { .zero }
    public var bottomLeft: CGPoint { .zero }
    public var bottomRight: CGPoint { .zero }
}
public class CITextFeature: CIFeature, @unchecked Sendable {
    public var subFeatures: [Any]? { nil }
    public var topLeft: CGPoint { .zero }
    public var topRight: CGPoint { .zero }
    public var bottomLeft: CGPoint { .zero }
    public var bottomRight: CGPoint { .zero }
}
open class CIDetector: NSObject, @unchecked Sendable {
    let kind: String
    public init?(ofType t: String, context: CIContext?, options: [String: Any]? = nil) { guard [CIDetectorTypeFace, CIDetectorTypeRectangle, CIDetectorTypeQRCode, CIDetectorTypeText].contains(t) else { return nil }; kind = t }
    open func features(in i: CIImage) -> [CIFeature] { features(in: i, options: nil) }
    open func features(in i: CIImage, options: [String: Any]?) -> [CIFeature] { unready("finding things in pictures (\(kind))") }
}
