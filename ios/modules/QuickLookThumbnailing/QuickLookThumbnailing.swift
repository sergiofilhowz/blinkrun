@_exported import CoreGraphics
@_exported import Foundation
@_exported import UniformTypeIdentifiers
@_exported import UIKit
import ImageIO

// A small picture of a file. Of a picture it's the picture itself; of other files there is only the sheet with its corner turned down.

public let QLThumbnailErrorDomain = "QLThumbnailErrorDomain"
public struct QLThumbnailError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { QLThumbnailErrorDomain }
    @_foreign("QLThumbnailErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = QLThumbnailError; case generationFailed, savingToURLFailed, noCachedThumbnail, noCloudThumbnail, requestInvalid, requestCancelled }
}
open class QLThumbnailRepresentation: NSObject, @unchecked Sendable {
    @_foreign("QLThumbnailRepresentationType") public enum RepresentationType: Int, Sendable { case icon, lowQualityThumbnail, thumbnail }
    public let type: RepresentationType, cgImage: CGImage, contentRect: CGRect
    private let scale: CGFloat
    open var uiImage: UIImage { UIImage(cgImage: cgImage, scale: scale, orientation: .up) }
    init(_ t: RepresentationType, _ i: CGImage, _ s: CGFloat) { (type, cgImage, scale, contentRect) = (t, i, s, CGRect(x: 0, y: 0, width: CGFloat(i.width) / s, height: CGFloat(i.height) / s)) }
}
open class QLThumbnailGenerator: NSObject, @unchecked Sendable {
    private static let only = QLThumbnailGenerator()
    open class var shared: QLThumbnailGenerator { only }
    open class Request: NSObject, NSCopying, @unchecked Sendable {
        @_foreign("QLThumbnailGenerationRequestRepresentationTypes") public struct RepresentationTypes: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let icon = Self(rawValue: 1), lowQualityThumbnail = Self(rawValue: 2), thumbnail = Self(rawValue: 4), all = Self(rawValue: .max) }
        open var contentType: UTType?, minimumDimension: CGFloat = 0, iconMode = false
        public let size: CGSize, scale: CGFloat, representationTypes: RepresentationTypes
        let url: URL
        fileprivate var isOver = false
        public init(fileAt u: URL, size s: CGSize, scale k: CGFloat, representationTypes t: RepresentationTypes) { (url, size, scale, representationTypes) = (u, s, k, t) }
        open func copy(with z: NSZone? = nil) -> Any { self }
    }
    private func make(_ r: Request) throws -> QLThumbnailRepresentation {
        if r.isOver { throw QLThumbnailError(.requestCancelled) }
        guard r.size.width > 0, r.size.height > 0, FileManager.default.fileExists(atPath: r.url.path) else { throw QLThumbnailError(.requestInvalid) }
        if !r.representationTypes.isDisjoint(with: [.thumbnail, .lowQualityThumbnail]), let s = CGImageSourceCreateWithURL(r.url as CFURL, nil), let i = CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary) {
            let k = min(r.size.width * r.scale / CGFloat(i.width), r.size.height * r.scale / CGFloat(i.height), 1), (w, h) = (max(1, Int((CGFloat(i.width) * k).rounded())), max(1, Int((CGFloat(i.height) * k).rounded())))
            guard let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue) else { throw QLThumbnailError(.generationFailed) }
            c.interpolationQuality = .high; c.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h))
            if let small = c.makeImage() { return QLThumbnailRepresentation(.thumbnail, small, r.scale) }
        }
        guard r.representationTypes.contains(.icon) else { throw QLThumbnailError(.generationFailed) }
        // A sheet, whose upper right corner is turned down
        let f = UIGraphicsImageRendererFormat(); f.scale = r.scale
        let h = min(r.size.height, r.size.width / 0.78), w = h * 0.78, ear = w * 0.3
        let i = UIGraphicsImageRenderer(size: CGSize(width: w, height: h), format: f).image { _ in
            let p = UIBezierPath(); p.move(to: .zero); p.addLine(to: CGPoint(x: w - ear, y: 0)); p.addLine(to: CGPoint(x: w, y: ear)); p.addLine(to: CGPoint(x: w, y: h)); p.addLine(to: CGPoint(x: 0, y: h)); p.close()
            UIColor.white.setFill(); p.fill(); UIColor(white: 0.78, alpha: 1).setStroke(); p.lineWidth = 1 / r.scale; p.stroke()
            let e = UIBezierPath(); e.move(to: CGPoint(x: w - ear, y: 0)); e.addLine(to: CGPoint(x: w - ear, y: ear)); e.addLine(to: CGPoint(x: w, y: ear)); e.close(); UIColor(white: 0.9, alpha: 1).setFill(); e.fill(); e.stroke()
        }
        return QLThumbnailRepresentation(.icon, i.cgImage!, r.scale)
    }
    open func generateBestRepresentation(for r: Request, completion f: @escaping @Sendable (QLThumbnailRepresentation?, (any Error)?) -> Void) { DispatchQueue.global().async { do { f(try self.make(r), nil) } catch { f(nil, error) } } }
    open func generateBestRepresentation(for r: Request) async throws -> QLThumbnailRepresentation { try make(r) }
    open func generateRepresentations(for r: Request, update f: ((QLThumbnailRepresentation?, QLThumbnailRepresentation.RepresentationType, (any Error)?) -> Void)? = nil) { DispatchQueue.global().async { do { let t = try self.make(r); f?(t, t.type, nil) } catch { f?(nil, .thumbnail, error) } } }
    open func saveBestRepresentation(for r: Request, to u: URL, contentType t: String, completion f: @escaping ((any Error)?) -> Void) {
        DispatchQueue.global().async {
            do {
                let i = try self.make(r).cgImage
                guard let d = CGImageDestinationCreateWithURL(u as CFURL, t as CFString, 1, nil) else { throw QLThumbnailError(.savingToURLFailed) }
                CGImageDestinationAddImage(d, i, nil)
                f(CGImageDestinationFinalize(d) ? nil : QLThumbnailError(.savingToURLFailed))
            } catch { f(error) }
        }
    }
    open func cancel(_ r: Request) { r.isOver = true }
}
/// What an extension hands out for a file of its own kind
open class QLFileThumbnailRequest: NSObject, @unchecked Sendable { public let maximumSize: CGSize, minimumSize: CGSize, scale: CGFloat, fileURL: URL; init(_ u: URL, _ s: CGSize, _ k: CGFloat) { (fileURL, maximumSize, minimumSize, scale) = (u, s, .zero, k) } }
open class QLThumbnailReply: NSObject, @unchecked Sendable { open var extensionBadge = ""; public init(contextSize: CGSize, drawing: @escaping (CGContext) -> Bool) {}; public init(contextSize: CGSize, currentContextDrawing: @escaping () -> Bool) {}; public init(imageFileURL: URL) {} }
open class QLThumbnailProvider: NSObject, @unchecked Sendable { public override init() {}; open func provideThumbnail(for r: QLFileThumbnailRequest, _ f: @escaping (QLThumbnailReply?, (any Error)?) -> Void) { f(nil, nil) } }
