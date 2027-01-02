@_exported import CoreGraphics
@_exported import CoreVideo
@_exported import Foundation
import ImageIO

// What a model takes and gives: numbers, words, pictures, arrays, and what has them by their names.

public let MLModelErrorDomain = "com.apple.CoreML"
public struct MLModelError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { MLModelErrorDomain }
    @_foreign("MLModelError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = MLModelError; case generic, featureType, io = 3, customLayer, customModel, update, parameters, modelDecryptionKeyFetch, modelDecryption, modelCollection, predictionCancelled }
    public static var generic: Code { .generic }; public static var featureType: Code { .featureType }; public static var io: Code { .io }; public static var customLayer: Code { .customLayer }
    public static var customModel: Code { .customModel }; public static var update: Code { .update }; public static var parameters: Code { .parameters }; public static var modelDecryptionKeyFetch: Code { .modelDecryptionKeyFetch }
    public static var modelDecryption: Code { .modelDecryption }; public static var modelCollection: Code { .modelCollection }; public static var predictionCancelled: Code { .predictionCancelled }
}
func wrong(_ c: MLModelError.Code, _ words: String) -> NSError { NSError(domain: MLModelErrorDomain, code: c.rawValue, userInfo: [NSLocalizedDescriptionKey: words]) }

@_foreign public enum MLFeatureType: Int, Sendable { case invalid, int64, double, string, image, multiArray, dictionary, sequence, state }
extension MLFeatureType { var word: String { ["Invalid", "Int", "Double", "String", "Image", "MultiArray", "Dictionary", "Sequence", "State"][rawValue] } }

// MARK: One value

open class MLFeatureValue: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    enum Own { case none, int64(Int64), double(Double), string(String), image(CVPixelBuffer), array(MLMultiArray), dictionary([AnyHashable: NSNumber]), sequence(MLSequence) }
    let own: Own
    public let type: MLFeatureType
    init(_ o: Own, _ t: MLFeatureType) { (own, type) = (o, t); super.init() }
    public convenience init(int64 v: Int64) { self.init(.int64(v), .int64) }
    public convenience init(double v: Double) { self.init(.double(v), .double) }
    public convenience init(string v: String) { self.init(.string(v), .string) }
    public convenience init(multiArray v: MLMultiArray) { self.init(.array(v), .multiArray) }
    public convenience init(pixelBuffer v: CVPixelBuffer) { self.init(.image(v), .image) }
    public convenience init(sequence v: MLSequence) { self.init(.sequence(v), .sequence) }
    public convenience init(undefined t: MLFeatureType) { self.init(.none, t) }
    /// Its keys are all words or all whole numbers.
    public convenience init(dictionary v: [AnyHashable: NSNumber]) throws {
        guard v.keys.allSatisfy({ $0.base is String }) || v.keys.allSatisfy({ whole($0) != nil }) else { throw wrong(.featureType, "Dictionary keys must be all strings or all integers.") }
        self.init(.dictionary(v), .dictionary)
    }
    open var isUndefined: Bool { if case .none = own { return true }; return false }
    open var int64Value: Int64 { if case .int64(let v) = own { return v }; return 0 }
    open var doubleValue: Double { if case .double(let v) = own { return v }; return 0 }
    open var stringValue: String { if case .string(let v) = own { return v }; return "" }
    open var multiArrayValue: MLMultiArray? { if case .array(let v) = own { return v }; return nil }
    open var imageBufferValue: CVPixelBuffer? { if case .image(let v) = own { return v }; return nil }
    open var dictionaryValue: [AnyHashable: NSNumber] { if case .dictionary(let v) = own { return v }; return [:] }
    open var sequenceValue: MLSequence? { if case .sequence(let v) = own { return v }; return nil }
    open func isEqual(to o: MLFeatureValue) -> Bool {
        guard isUndefined == o.isUndefined, type == o.type || type.rawValue < 3 && o.type.rawValue < 3 else { return false }
        return switch (own, o.own) {
        case (.none, .none): true
        case (.int64(let a), .int64(let b)): a == b
        case (.double(let a), .double(let b)): a == b
        case (.int64(let a), .double(let b)), (.double(let b), .int64(let a)): Double(a) == b
        case (.string(let a), .string(let b)): a == b
        case (.dictionary(let a), .dictionary(let b)): a == b
        case (.array(let a), .array(let b)): a.isEqual(b)
        case (.sequence(let a), .sequence(let b)): a.type == b.type && a.stringValues == b.stringValues && a.int64Values == b.int64Values
        case (.image(let a), .image(let b)): a === b
        default: false
        }
    }
    open override func isEqual(_ o: Any?) -> Bool { (o as? MLFeatureValue).map { isEqual(to: $0) } ?? false }
    open override var hash: Int { switch own { case .int64(let v): v.hashValue; case .double(let v): v.hashValue; case .string(let v): v.hashValue; default: type.rawValue } }
    open override var description: String {
        switch own {
        case .none: "\(type.word) : (null)"
        case .int64(let v): "Int : \(v)"
        case .double(let v): "Double : \(v)"
        case .string(let v): "String : \(v)"
        case .image(let v): "Image : \(v)"
        case .array(let v): "MultiArray : \(v)"
        case .dictionary(let v): "Dictionary : \(v as NSDictionary)"
        case .sequence(let v): "Sequence : \(v)"
        }
    }
    open func copy(with z: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) {
        c.encode(type.rawValue, forKey: "type")
        switch own {
        case .int64(let v): c.encode(v, forKey: "value")
        case .double(let v): c.encode(v, forKey: "value")
        case .string(let v): c.encode(v as NSString, forKey: "value")
        case .array(let v): c.encode(v, forKey: "value")
        case .dictionary(let v): c.encode(v as NSDictionary, forKey: "value")
        case .none: break
        default: unready("a \(type.word.lowercased()) of CoreML's in an archive")
        }
    }
    public required convenience init?(coder c: NSCoder) {
        guard let t = MLFeatureType(rawValue: c.decodeInteger(forKey: "type")) else { return nil }
        guard c.containsValue(forKey: "value") else { self.init(.none, t); return }
        switch t {
        case .int64: self.init(int64: c.decodeInt64(forKey: "value"))
        case .double: self.init(double: c.decodeDouble(forKey: "value"))
        case .string: self.init(string: c.decodeObject(of: NSString.self, forKey: "value") as String? ?? "")
        case .multiArray: guard let a = c.decodeObject(of: MLMultiArray.self, forKey: "value") else { return nil }; self.init(multiArray: a)
        default: return nil
        }
    }
}
func whole(_ k: AnyHashable) -> Int64? { k.base is String ? nil : (k.base as? NSNumber)?.int64Value ?? (k.base as? any BinaryInteger).map { Int64($0) } }
/// What an app writes for a value of a dictionary of features.
func value(_ v: Any) -> MLFeatureValue? {
    switch v {
    case let v as MLFeatureValue: v
    case let v as String: MLFeatureValue(string: v)
    case let v as MLMultiArray: MLFeatureValue(multiArray: v)
    case let v as MLSequence: MLFeatureValue(sequence: v)
    case let v as CVPixelBuffer: MLFeatureValue(pixelBuffer: v)
    case let v as Double: MLFeatureValue(double: v)
    case let v as Float: MLFeatureValue(double: Double(v))
    case let v as any BinaryInteger: MLFeatureValue(int64: Int64(v))
    case let v as NSNumber: CFNumberIsFloatType(v) ? MLFeatureValue(double: v.doubleValue) : MLFeatureValue(int64: v.int64Value)
    case let v as [AnyHashable: NSNumber]: try? MLFeatureValue(dictionary: v)
    default: nil
    }
}

open class MLSequence: NSObject, NSSecureCoding, @unchecked Sendable {
    public let type: MLFeatureType, stringValues: [String], int64Values: [NSNumber]
    private init(_ t: MLFeatureType, _ s: [String], _ i: [NSNumber]) { (type, stringValues, int64Values) = (t, s, i) }
    public convenience init(empty t: MLFeatureType) { self.init(t, [], []) }
    public convenience init(strings s: [String]) { self.init(.string, s, []) }
    public convenience init(int64s i: [NSNumber]) { self.init(.int64, [], i) }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(type.rawValue, forKey: "type"); c.encode(stringValues as NSArray, forKey: "strings"); c.encode(int64Values as NSArray, forKey: "numbers") }
    public required convenience init?(coder c: NSCoder) {
        self.init(MLFeatureType(rawValue: c.decodeInteger(forKey: "type")) ?? .string, c.decodeObject(of: [NSArray.self, NSString.self], forKey: "strings") as? [String] ?? [], c.decodeObject(of: [NSArray.self, NSNumber.self], forKey: "numbers") as? [NSNumber] ?? [])
    }
}

// MARK: Values by their names

public protocol MLFeatureProvider { var featureNames: Set<String> { get }; func featureValue(for featureName: String) -> MLFeatureValue? }
open class MLDictionaryFeatureProvider: NSObject, MLFeatureProvider, NSFastEnumeration, NSSecureCoding, @unchecked Sendable {
    public let dictionary: [String: MLFeatureValue]
    public init(dictionary d: [String: Any]) throws {
        dictionary = try d.reduce(into: [:]) { all, one in
            guard let v = value(one.value) else { throw wrong(.featureType, "Unable to convert value for feature \(one.key) to an MLFeatureValue.") }
            all[one.key] = v
        }
    }
    init(own: [String: MLFeatureValue]) { dictionary = own }
    open var featureNames: Set<String> { Set(dictionary.keys) }
    open func featureValue(for n: String) -> MLFeatureValue? { dictionary[n] }
    open subscript(n: String) -> MLFeatureValue? { dictionary[n] }
    open override var description: String { "<MLDictionaryFeatureProvider: \(dictionary as NSDictionary)>" }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(dictionary as NSDictionary, forKey: "dictionary") }
    public required init?(coder c: NSCoder) { dictionary = c.decodeObject(of: [NSDictionary.self, NSString.self, MLFeatureValue.self], forKey: "dictionary") as? [String: MLFeatureValue] ?? [:] }
}
public protocol MLBatchProvider { var count: Int { get }; func features(at index: Int) -> any MLFeatureProvider }
open class MLArrayBatchProvider: NSObject, MLBatchProvider, @unchecked Sendable {
    public let array: [any MLFeatureProvider]
    public init(array a: [any MLFeatureProvider]) { array = a }
    public init(dictionary d: [String: [Any]]) throws {
        let n = d.values.first?.count ?? 0
        guard d.values.allSatisfy({ $0.count == n }) else { throw wrong(.generic, "All arrays in the dictionary must have the same length.") }
        array = try (0..<n).map { i in try MLDictionaryFeatureProvider(dictionary: d.mapValues { $0[i] }) }
    }
    open var count: Int { array.count }
    open func features(at i: Int) -> any MLFeatureProvider { array[i] }
}

// MARK: Pictures

extension MLFeatureValue {
    public struct ImageOption: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let cropRect = Self(rawValue: "MLFeatureValueImageOptionCropRect"), cropAndScale = Self(rawValue: "MLFeatureValueImageOptionCropAndScale") }
    public convenience init(cgImage i: CGImage, orientation o: CGImagePropertyOrientation = .up, pixelsWide w: Int, pixelsHigh h: Int, pixelFormatType f: OSType, options: [ImageOption: Any]? = nil) throws {
        // 0: the middle that fills it, 1: all of it with edges, 2: all of it, stretched, which is so where nothing is said.
        let way = (options?[.cropAndScale] as? NSNumber)?.intValue ?? 2, part = options?[.cropRect] as? CGRect ?? CGRect(x: 0, y: 0, width: 1, height: 1)
        self.init(pixelBuffer: try picture(i, o, w, h, f, way, part))
    }
    public convenience init(imageAt u: URL, orientation o: CGImagePropertyOrientation = .up, pixelsWide w: Int, pixelsHigh h: Int, pixelFormatType f: OSType, options: [ImageOption: Any]? = nil) throws {
        guard let s = CGImageSourceCreateWithURL(u as CFURL, nil), let i = CGImageSourceCreateImageAtIndex(s, 0, nil) else { throw wrong(.generic, "Could not load image at \(u.path).") }
        try self.init(cgImage: i, orientation: o, pixelsWide: w, pixelsHigh: h, pixelFormatType: f, options: options)
    }
    public convenience init(cgImage i: CGImage, orientation o: CGImagePropertyOrientation = .up, constraint c: MLImageConstraint, options: [ImageOption: Any]? = nil) throws { try self.init(cgImage: i, orientation: o, pixelsWide: c.pixelsWide, pixelsHigh: c.pixelsHigh, pixelFormatType: c.pixelFormatType, options: options) }
    public convenience init(imageAt u: URL, orientation o: CGImagePropertyOrientation = .up, constraint c: MLImageConstraint, options: [ImageOption: Any]? = nil) throws { try self.init(imageAt: u, orientation: o, pixelsWide: c.pixelsWide, pixelsHigh: c.pixelsHigh, pixelFormatType: c.pixelFormatType, options: options) }
}
private func canvas(_ p: UnsafeMutableRawPointer?, _ w: Int, _ h: Int, _ row: Int, _ info: UInt32, grey: Bool = false) throws -> CGContext {
    guard let c = CGContext(data: p, width: w, height: h, bitsPerComponent: 8, bytesPerRow: row, space: grey ? CGColorSpaceCreateDeviceGray() : CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info) else { throw wrong(.generic, "Could not draw into a pixel buffer.") }
    return c
}
private let light: [Float] = (0..<256).map { let v = Float($0) / 255; return v <= 0.04045 ? v / 12.92 : powf((v + 0.055) / 1.055, 2.4) }
private func seen(_ v: Float) -> UInt8 { UInt8(max(0, min(255, (v <= 0.0031308 ? v * 12.92 : 1.055 * powf(v, 1 / 2.4) - 0.055) * 255 + 0.5))) }
/// A picture in the size that a model wants: `way` as in Vision's `VNImageCropAndScaleOption`. As Apple's, it is halved as it is
/// until it is less than twice too large, and then each point is mixed of its four neighbours by their light.
func picture(_ i: CGImage, _ o: CGImagePropertyOrientation, _ w: Int, _ h: Int, _ format: OSType, _ way: Int, _ part: CGRect) throws -> CVPixelBuffer {
    var made: CVPixelBuffer?
    guard CVPixelBufferCreate(nil, w, h, format, nil, &made) == kCVReturnSuccess, let b = made else { throw wrong(.generic, "Could not create a pixel buffer of \(w) x \(h).") }
    let grey = format == kCVPixelFormatType_OneComponent8
    guard grey || format == kCVPixelFormatType_32BGRA || format == kCVPixelFormatType_32ARGB else { unready("a picture for a model in the format \(format)") }
    let turned = o.rawValue > 4, all = turned ? CGSize(width: i.height, height: i.width) : CGSize(width: i.width, height: i.height)
    // The part that is asked for goes from 0 to 1, from the lower left.
    let cut = CGRect(x: part.minX * all.width, y: (1 - part.maxY) * all.height, width: part.width * all.width, height: part.height * all.height), (kx, ky) = (CGFloat(w) / cut.width, CGFloat(h) / cut.height), k = way == 0 ? max(kx, ky) : min(kx, ky), (sx, sy) = way == 2 ? (kx, ky) : (k, k)
    func halves(_ s: CGFloat) -> CGFloat { var n: CGFloat = 1; while s * n * 2 <= 1 { n *= 2 }; return n }
    let (hx, hy) = (halves(sx), halves(sy)), (wide, high) = (max(1, Int((all.width / hx).rounded(.up))), max(1, Int((all.height / hy).rounded(.up))))
    let first = CGImageAlphaInfo.premultipliedFirst.rawValue, blueFirst = first | CGBitmapInfo.byteOrder32Little.rawValue
    var from = [UInt8](repeating: 0, count: wide * high * 4), to = [UInt8](repeating: 0, count: w * h * 4)
    try from.withUnsafeMutableBytes { p in
        let c = try canvas(p.baseAddress, wide, high, wide * 4, blueFirst)
        c.interpolationQuality = .medium
        c.translateBy(x: 0, y: CGFloat(high) - all.height / hy)
        c.scaleBy(x: 1 / hx, y: 1 / hy)
        switch o {
        case .up: break
        case .upMirrored: c.concatenate(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: all.width, ty: 0))
        case .down: c.concatenate(CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: all.width, ty: all.height))
        case .downMirrored: c.concatenate(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: all.height))
        case .left: c.concatenate(CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: all.width, ty: 0))
        case .right: c.concatenate(CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: all.height))
        case .leftMirrored: c.concatenate(CGAffineTransform(a: 0, b: -1, c: -1, d: 0, tx: all.width, ty: all.height))
        case .rightMirrored: c.concatenate(CGAffineTransform(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0))
        @unknown default: break
        }
        c.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
    }
    /// For each point of a side: its two neighbours, and how much of the second. What lies outside of the picture is black.
    func places(_ n: Int, _ s: CGFloat, _ length: CGFloat, _ from: CGFloat, _ by: CGFloat, _ count: Int) -> [(a: Int, b: Int, t: Float, all: Float)] {
        let free = (CGFloat(n) - length * s) / 2
        return (0..<n).map { j in
            let at = CGFloat(j) + 0.5 - free, x = (from + at / s) / by - 0.5, low = x.rounded(.down)
            return (max(0, min(count - 1, Int(low))), max(0, min(count - 1, Int(low) + 1)), Float(x - low), Float(max(0, min(1, min(at, length * s - at) + 0.5))))
        }
    }
    let xs = places(w, sx, cut.width, cut.minX, hx, wide), ys = places(h, sy, cut.height, cut.minY, hy, high)
    try to.withUnsafeMutableBytes { q in
        from.withUnsafeBufferPointer { p in light.withUnsafeBufferPointer { light in
            for y in 0..<h { let (top, low, v, _) = ys[y]; for x in 0..<w {
                let (l, r, u, _) = xs[x], cover = ys[y].all * xs[x].all, at = (y * w + x) * 4
                for c in 0..<3 {
                    let a = light[Int(p[(top * wide + l) * 4 + c])] * (1 - u) + light[Int(p[(top * wide + r) * 4 + c])] * u, b = light[Int(p[(low * wide + l) * 4 + c])] * (1 - u) + light[Int(p[(low * wide + r) * 4 + c])] * u
                    let e = seen(a * (1 - v) + b * v)
                    q[at + c] = cover < 1 ? UInt8(Float(e) * cover) : e
                }
                q[at + 3] = 255
            } }
        } }
        guard let small = try canvas(q.baseAddress, w, h, w * 4, blueFirst).makeImage() else { return }
        try canvas(CVPixelBufferGetBaseAddress(b), w, h, CVPixelBufferGetBytesPerRow(b), grey ? CGImageAlphaInfo.none.rawValue : format == kCVPixelFormatType_32BGRA ? blueFirst : first, grey: grey).draw(small, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    return b
}
