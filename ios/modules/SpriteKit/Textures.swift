import UIKit
@_spi(Modules) import CoreGraphics

// Pictures that sprites show: each a part of an image that may be there once for many.

@_foreign public enum SKTextureFilteringMode: Int, Sendable { case nearest, linear }

open class SKTexture: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    /// The image that it is a part of, in px with its first row at the top, and how large it is in points
    private final class Sheet: @unchecked Sendable {
        private var has: (CGImage, CGSize)?, make: (() -> (CGImage, CGSize))?
        let name: String?
        init(_ n: String?, _ f: @escaping () -> (CGImage, CGSize)) { (name, make) = (n, f) }
        var image: (CGImage, CGSize) { if let has { return has }; let i = make!(); (has, make) = (i, nil); return i }
    }
    private let sheet: Sheet, part: CGRect
    open var filteringMode = SKTextureFilteringMode.linear, usesMipmaps = false
    private init(_ s: Sheet, _ r: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1)) { (sheet, part) = (s, r) }
    init(_ i: CGImage, points s: CGSize) { (sheet, part) = (Sheet(nil) { (i, s) }, CGRect(x: 0, y: 0, width: 1, height: 1)) }
    public convenience init(imageNamed n: String) { self.init(n, UIImage(named: n) == nil ? SKTextureAtlas.find(n) : nil) }
    convenience init(_ n: String, _ i: UIImage?) {
        self.init(Sheet(n) {
            if let i = i ?? UIImage(named: n) ?? UIImage(named: (n as NSString).deletingPathExtension) { return Self.px(i) }
            print("SKTexture: Error loading image resource: \"\(n)\"")
            return (Self.missing, CGSize(width: 128, height: 128))
        })
    }
    public convenience init(image: UIImage) { self.init(Sheet(nil) { Self.px(image) }) }
    public convenience init(cgImage: CGImage) { self.init(Sheet(nil) { (cgImage, CGSize(width: cgImage.width, height: cgImage.height)) }) }
    public convenience init(rect: CGRect, in t: SKTexture) {
        let p = t.part
        self.init(t.sheet, CGRect(x: p.minX + rect.minX * p.width, y: p.minY + rect.minY * p.height, width: rect.width * p.width, height: rect.height * p.height))
        filteringMode = t.filteringMode
    }
    /// Four bytes a px: red, green, blue and how opaque, with the first row at the bottom
    public convenience init(data: Data, size: CGSize) { self.init(data: data, size: size, flipped: false) }
    public convenience init(data: Data, size: CGSize, rowLength: UInt32, alignment: UInt32) {
        let row = Int(rowLength) * 4, w = Int(size.width) * 4
        self.init(data: row == w || row == 0 ? data : Data((0..<Int(size.height)).flatMap { data[(data.startIndex + $0 * row)..<(data.startIndex + $0 * row + w)] }), size: size, flipped: false)
    }
    public convenience init(data: Data, size: CGSize, flipped: Bool) {
        let (w, h) = (Int(size.width), Int(size.height))
        self.init(Sheet(nil) { (Self.made(flipped ? data : Data((0..<h).reversed().flatMap { data[(data.startIndex + $0 * w * 4)..<(data.startIndex + ($0 + 1) * w * 4)] }), w, h), CGSize(width: w, height: h)) })
    }
    public convenience init(noiseWithSmoothness s: CGFloat, size: CGSize, grayscale: Bool) { self.init(vectorNoise: s, size, grayscale ? 1 : 3) }
    public convenience init(vectorNoiseWithSmoothness s: CGFloat, size: CGSize) { self.init(vectorNoise: s, size, 3) }
    private convenience init(vectorNoise s: CGFloat, _ size: CGSize, _ n: Int) {
        let (w, h) = (max(1, Int(size.width)), max(1, Int(size.height)))
        self.init(Sheet(nil) {
            // Random values on a grid that is wider the smoother it is to be, with what lies between them
            let cell = max(1, s * 32), cols = Int(CGFloat(w) / cell) + 2, rows = Int(CGFloat(h) / cell) + 2
            let grid = (0..<(cols * rows * n)).map { _ in CGFloat.random(in: 0...255) }
            var out = Data(count: w * h * 4)
            for y in 0..<h {
                for x in 0..<w {
                    let (u, v) = (CGFloat(x) / cell, CGFloat(y) / cell), (i, k) = (Int(u), Int(v)), (a, b) = (u - CGFloat(i), v - CGFloat(k))
                    for c in 0..<3 {
                        func g(_ i: Int, _ k: Int) -> CGFloat { grid[(k * cols + i) * n + c % n] }
                        out[(y * w + x) * 4 + c] = UInt8((g(i, k) * (1 - a) + g(i + 1, k) * a) * (1 - b) + (g(i, k + 1) * (1 - a) + g(i + 1, k + 1) * a) * b)
                    }
                    out[(y * w + x) * 4 + 3] = 255
                }
            }
            return (Self.made(out, w, h), CGSize(width: w, height: h))
        })
    }
    public required convenience init?(coder c: NSCoder) {
        if let n = (c.decodeObject(forKey: "_subTextureName") ?? c.decodeObject(forKey: "_imgName")) as? String { self.init(imageNamed: n) } else {
            // Its picture is there itself, as a PNG, with how large it is in points.
            let s = (c.decodeObject(forKey: "_size") as? NSValue)?.cgSizeValue, r = (c.decodeObject(forKey: "_textRect") as? NSValue)?.cgRectValue
            guard let d = c.decodeObject(forKey: "_imageData") as? Data, let i = UIImage(data: d)?.cgImage else { return nil }
            let part = r ?? CGRect(x: 0, y: 0, width: 1, height: 1)
            self.init(Sheet(nil) { (i, s.map { CGSize(width: $0.width / max(part.width, 1e-9), height: $0.height / max(part.height, 1e-9)) } ?? CGSize(width: i.width, height: i.height)) }, part)
        }
        filteringMode = SKTextureFilteringMode(rawValue: c.decodeInteger(forKey: "_filteringMode")) ?? .linear
    }
    public func encode(with c: NSCoder) {
        if let n = sheet.name { c.encode(n as Any?, forKey: "_imgName") } else {
            let i = image, whole = CGSize(width: i.width, height: i.height)
            c.encode(UIImage(cgImage: i).pngData() as Any?, forKey: "_imageData"); c.encode(true, forKey: "_isData")
            c.encode(NSValue(cgSize: whole) as Any?, forKey: "_pixelSize"); c.encode(NSValue(cgSize: size()) as Any?, forKey: "_size"); c.encode(NSValue(cgRect: part) as Any?, forKey: "_textRect")
        }
        c.encode(filteringMode.rawValue, forKey: "_filteringMode")
    }
    public class var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { let t = SKTexture(sheet, part); (t.filteringMode, t.usesMipmaps) = (filteringMode, usesMipmaps); return t }

    private static func made(_ d: Data, _ w: Int, _ h: Int) -> CGImage {
        CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: CGDataProvider(data: d as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    }
    private static func px(_ i: UIImage) -> (CGImage, CGSize) {
        if i.imageOrientation == .up, let c = i.seenImage { return (c, CGSize(width: CGFloat(c.width) / i.scale, height: CGFloat(c.height) / i.scale)) }
        let f = UIGraphicsImageRendererFormat()
        f.scale = i.scale
        return MainActor.assumeIsolated { (UIGraphicsImageRenderer(size: i.size, format: f).image { _ in i.draw(at: .zero) }.cgImage!, i.size) }
    }
    /// A red cross in a black frame, where there is no picture of that name
    private static let missing: CGImage = MainActor.assumeIsolated {
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 128, height: 128), format: f).image { c in
            UIColor.black.setFill(); c.fill(CGRect(x: 2, y: 2, width: 124, height: 124))
            UIColor.white.setFill(); c.fill(CGRect(x: 4, y: 4, width: 120, height: 120))
            UIColor(red: 0.894, green: 0.125, blue: 0, alpha: 1).setFill()
            let p = UIBezierPath()
            for (i, (x, y)) in [(18, 13), (46.5, 13), (65, 42), (83.5, 13), (111.5, 13), (80.5, 63), (112.5, 115), (83.5, 115), (64, 82), (44.5, 115), (15.5, 115), (48, 63)].enumerated() as EnumeratedSequence<[(Double, Double)]> { if i == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) } }
            p.close(); p.fill()
        }.cgImage!
    }

    open func textureRect() -> CGRect { part }
    /// In points
    open func size() -> CGSize { let s = sheet.image.1; return CGSize(width: s.width * part.width, height: s.height * part.height) }
    var image: CGImage { sheet.image.0 }
    /// Its part of the image in px, where y goes down
    var piece: CGRect { let (i, _) = sheet.image, w = CGFloat(i.width), h = CGFloat(i.height); return CGRect(x: part.minX * w, y: (1 - part.maxY) * h, width: part.width * w, height: part.height * h) }
    open func cgImage() -> CGImage { let r = piece, i = image; return r == CGRect(x: 0, y: 0, width: i.width, height: i.height) ? i : i.cropping(to: r) ?? i }
    open func preload(completionHandler f: @escaping () -> Void) { _ = sheet.image; DispatchQueue.main.async { f() } }
    open class func preload(_ all: [SKTexture], withCompletionHandler f: @escaping () -> Void) { for t in all { _ = t.sheet.image }; DispatchQueue.main.async { f() } }
    open func generatingNormalMap() -> Self { unready("the light and shade of a texture (generatingNormalMap)") }
    open func generatingNormalMap(withSmoothness: CGFloat, contrast: CGFloat) -> Self { unready("the light and shade of a texture (generatingNormalMap)") }
    open func applying(_ f: CIFilter) -> Self {
        f.setValue(CIImage(cgImage: cgImage()), forKey: kCIInputImageKey)
        guard let o = f.outputImage, let i = CIContext().createCGImage(o, from: o.extent) else { return self }
        let (own, s) = sheet.image
        return SKTexture(i, points: CGSize(width: CGFloat(i.width) * s.width / CGFloat(own.width), height: CGFloat(i.height) * s.height / CGFloat(own.height))) as! Self
    }
    /// How opaque each px of it is, row by row from the top
    func cover() -> (w: Int, h: Int, alpha: [UInt8]) {
        let i = cgImage(), (w, h) = (i.width, i.height)
        var all = [UInt8](repeating: 0, count: w * h * 4)
        all.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h)) }
        return (w, h, stride(from: 3, to: all.count, by: 4).map { all[$0] })
    }
    open override var description: String {
        let s = size()
        return "<SKTexture> '\(sheet.name ?? "<data>")' (\(Int(s.width)) x \(Int(s.height)))"
    }
}

/// One whose px an app changes itself
open class SKMutableTexture: SKTexture, @unchecked Sendable {
    public init(size: CGSize) { unready("a texture whose px an app changes (SKMutableTexture)") }
    public required convenience init?(coder: NSCoder) { unready("a texture whose px an app changes (SKMutableTexture)") }
    open func modifyPixelData(_ f: @escaping (UnsafeMutableRawPointer?, Int) -> Void) { unready("a texture whose px an app changes (SKMutableTexture)") }
}

/// Pictures that belong together: a folder `.atlas` beside the app's other files, or one in a catalogue. They are found by their names alone too.
open class SKTextureAtlas: NSObject, NSSecureCoding, @unchecked Sendable {
    private let names: [String: String], given: [String: Any], title: String
    private init(_ t: String, _ n: [String: String], _ g: [String: Any] = [:]) { (title, names, given) = (t, n, g) }
    public convenience init(named n: String) { self.init(n, Self.all[n] ?? [:]); if names.isEmpty { print("Texture Atlas \"\(n)\" can not be found.") } }
    public convenience init(dictionary d: [String: Any]) { self.init("", [:], d) }
    public required convenience init?(coder c: NSCoder) { guard let n = c.decodeObject(forKey: "_atlasName") as? String else { return nil }; self.init(named: n) }
    public func encode(with c: NSCoder) { c.encode(title as Any?, forKey: "_atlasName") }
    public class var supportsSecureCoding: Bool { true }
    open override var description: String { "<SKTextureAtlas> '\(title)' \(textureNames.count) textures:\n (\n\(textureNames.map { "    \"\(textureNamed($0))\"" }.joined(separator: ",\n"))\n)" }
    open var textureNames: [String] { given.isEmpty ? names.keys.sorted() : given.keys.sorted() }
    open func textureNamed(_ n: String) -> SKTexture {
        if let g = given[n] ?? given[Self.bare(n)] { return g as? SKTexture ?? (g as? UIImage).map { SKTexture(image: $0) } ?? (g as? String).map { SKTexture(imageNamed: $0) } ?? SKTexture(imageNamed: n) }
        let own = names[n] == nil ? names.keys.sorted().first { Self.bare($0) == Self.bare(n) } ?? n : n
        return SKTexture(own, names[own].flatMap(Self.read))
    }
    open func preload(completionHandler f: @escaping () -> Void) { DispatchQueue.main.async { f() } }
    open class func preloadTextureAtlases(_ all: [SKTextureAtlas], withCompletionHandler f: @escaping () -> Void) { DispatchQueue.main.async { f() } }
    open class func preloadTextureAtlasesNamed(_ all: [String], withCompletionHandler f: @escaping ((any Error)?, [SKTextureAtlas]) -> Void) { DispatchQueue.main.async { f(nil, all.map { SKTextureAtlas(named: $0) }) } }

    /// Of each folder, what is in it: the name with its ending and where it lies, or the name that a catalogue has for it
    private static let all: [String: [String: String]] = {
        var all: [String: [String: String]] = [:]
        let files = FileManager.default, top = Bundle.main.bundlePath
        func look(_ f: String, _ deep: Int) {
            for n in ((try? files.contentsOfDirectory(atPath: f)) ?? []).sorted() {
                let p = f + "/" + n, name = (n as NSString).deletingPathExtension
                switch (n as NSString).pathExtension {
                case "atlas", "atlasc": for i in (try? files.contentsOfDirectory(atPath: p)) ?? [] where ["png", "jpg", "jpeg"].contains((i as NSString).pathExtension.lowercased()) { all[name, default: [:]][sharp(i)] = best(all[name]?[sharp(i)], p + "/" + i) }
                case "spriteatlas": for i in (try? files.contentsOfDirectory(atPath: p)) ?? [] where i.hasSuffix(".imageset") { let n = (i as NSString).deletingPathExtension; all[name, default: [:]][n] = n }
                case "xcassets", "": if deep < 6, n != "Contents.json", files.fileExists(atPath: p + "/Contents.json") || n.hasSuffix(".xcassets") { look(p, deep + 1) }
                default: break
                }
            }
        }
        look(top, 0)
        return all
    }()
    /// `a@2x~iphone.png` is the picture `a.png`.
    private static func sharp(_ n: String) -> String { ["@3x", "@2x", "@1x", "~iphone", "~ipad"].reduce(n) { $0.replacingOccurrences(of: $1, with: "") } }
    private static func best(_ a: String?, _ b: String) -> String { func k(_ s: String) -> Int { s.contains("~ipad") ? -1 : s.contains("@3x") ? 3 : s.contains("@2x") ? 2 : 1 }; return a.map { k($0) >= k(b) ? $0 : b } ?? b }
    private static func bare(_ n: String) -> String { ["png", "jpg", "jpeg"].contains((n as NSString).pathExtension.lowercased()) ? (n as NSString).deletingPathExtension : n }
    private static func read(_ place: String) -> UIImage? {
        guard place.hasPrefix("/") else { return UIImage(named: place) }
        return FileManager.default.contents(atPath: place).flatMap { UIImage(data: $0, scale: place.contains("@3x") ? 3 : place.contains("@2x") ? 2 : 1) }
    }
    static func find(_ n: String) -> UIImage? { for (_, one) in all.sorted(by: { $0.key < $1.key }) { if let p = one[n] ?? one.first(where: { bare($0.key) == n })?.value { return read(p) } }; return nil }
}

// MARK: Given to the graphics processor at Apple's

/// A program of Apple's for each px: there is nothing here that could run it, so that it can be made and not be used.
open class SKShader: NSObject, NSCopying, NSSecureCoding {
    open var source: String?, uniforms: [SKUniform] = [], attributes: [SKAttribute] = []
    public override init() {}
    public init(source: String) { self.source = source }
    public init(source: String, uniforms: [SKUniform]) { (self.source, self.uniforms) = (source, uniforms) }
    public init(fileNamed n: String) { source = Bundle.main.url(forResource: n.hasSuffix(".fsh") ? String(n.dropLast(4)) : n, withExtension: "fsh").flatMap { try? String(contentsOf: $0, encoding: .utf8) } }
    public required init?(coder c: NSCoder) { source = c.decodeObject(forKey: "_source") as? String }
    public func encode(with c: NSCoder) { c.encode(source as Any?, forKey: "_source") }
    public class var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { let s = SKShader(); (s.source, s.uniforms, s.attributes) = (source, uniforms, attributes); return s }
    open func addUniform(_ u: SKUniform) { uniforms.append(u) }
    open func uniformNamed(_ n: String) -> SKUniform? { uniforms.first { $0.name == n } }
    open func removeUniformNamed(_ n: String) { uniforms.removeAll { $0.name == n } }
    func isUsed() { unready("a node that is drawn by a shader (SKShader)") }
}
@_foreign public enum SKUniformType: Int, Sendable { case none, float, floatVector2, floatVector3, floatVector4, floatMatrix2, floatMatrix3, floatMatrix4, texture }
open class SKUniform: NSObject, NSCopying {
    public let name: String
    open private(set) var uniformType: SKUniformType
    private var own: [Float] = []
    open var textureValue: SKTexture? { didSet { uniformType = .texture } }
    public init(name: String) { (self.name, uniformType) = (name, .none) }
    public init(name: String, texture: SKTexture?) { (self.name, uniformType, textureValue) = (name, .texture, texture) }
    public init(name: String, float: Float) { (self.name, uniformType, own) = (name, .float, [float]) }
    public init(name: String, vectorFloat2 v: SIMD2<Float>) { (self.name, uniformType, own) = (name, .floatVector2, [v.x, v.y]) }
    public init(name: String, vectorFloat3 v: SIMD3<Float>) { (self.name, uniformType, own) = (name, .floatVector3, [v.x, v.y, v.z]) }
    public init(name: String, vectorFloat4 v: SIMD4<Float>) { (self.name, uniformType, own) = (name, .floatVector4, [v.x, v.y, v.z, v.w]) }
    private func at(_ i: Int) -> Float { i < own.count ? own[i] : 0 }
    open var floatValue: Float { get { at(0) } set { own = [newValue] } }
    open var vectorFloat2Value: SIMD2<Float> { get { SIMD2(at(0), at(1)) } set { own = [newValue.x, newValue.y] } }
    open var vectorFloat3Value: SIMD3<Float> { get { SIMD3(at(0), at(1), at(2)) } set { own = [newValue.x, newValue.y, newValue.z] } }
    open var vectorFloat4Value: SIMD4<Float> { get { SIMD4(at(0), at(1), at(2), at(3)) } set { own = [newValue.x, newValue.y, newValue.z, newValue.w] } }
    public func copy(with zone: NSZone? = nil) -> Any { let u = SKUniform(name: name); (u.textureValue, u.own, u.uniformType) = (textureValue, own, uniformType); return u }
}
@_foreign public enum SKAttributeType: Int, Sendable { case none, float, vectorFloat2, vectorFloat3, vectorFloat4, halfFloat, vectorHalfFloat2, vectorHalfFloat3, vectorHalfFloat4 }
open class SKAttribute: NSObject { public let name: String, type: SKAttributeType; public init(name: String, type: SKAttributeType) { (self.name, self.type) = (name, type) } }
open class SKWarpGeometry: NSObject {}
/// A grid of points and where each of them goes
open class SKWarpGeometryGrid: SKWarpGeometry {
    public let numberOfColumns: Int, numberOfRows: Int
    private var from: [SIMD2<Float>], to: [SIMD2<Float>]
    public init(columns: Int, rows: Int) { (numberOfColumns, numberOfRows) = (columns, rows); from = (0...rows).flatMap { r in (0...columns).map { SIMD2(Float($0) / Float(max(columns, 1)), Float(r) / Float(max(rows, 1))) } }; to = from }
    public convenience init(columns: Int, rows: Int, sourcePositions: [SIMD2<Float>] = [], destinationPositions: [SIMD2<Float>] = []) { self.init(columns: columns, rows: rows); if !sourcePositions.isEmpty { from = sourcePositions }; to = destinationPositions.isEmpty ? from : destinationPositions }
    open var vertexCount: Int { from.count }
    open func sourcePosition(at i: Int) -> SIMD2<Float> { from[i] }
    open func destPosition(at i: Int) -> SIMD2<Float> { to[i] }
}
@MainActor public protocol SKWarpable: NSObjectProtocol { var warpGeometry: SKWarpGeometry? { get set }; var subdivisionLevels: Int { get set } }
