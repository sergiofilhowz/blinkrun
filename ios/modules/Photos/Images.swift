import AVFoundation
import ImageIO
import Synchronization
import UIKit

// Pictures as large as they're asked for, out of their files.

public typealias PHImageRequestID = Int32
public let PHInvalidImageRequestID: PHImageRequestID = 0, PHImageManagerMaximumSize = CGSize(width: -1, height: -1)
public let PHImageResultIsInCloudKey = "PHImageResultIsInCloudKey", PHImageResultIsDegradedKey = "PHImageResultIsDegradedKey", PHImageResultRequestIDKey = "PHImageResultRequestIDKey", PHImageCancelledKey = "PHImageCancelledKey", PHImageErrorKey = "PHImageErrorKey"
public typealias PHAssetImageProgressHandler = (Double, (any Error)?, UnsafeMutablePointer<ObjCBool>, [AnyHashable: Any]?) -> Void
public typealias PHAssetVideoProgressHandler = PHAssetImageProgressHandler
public typealias PHAssetResourceProgressHandler = (Double) -> Void
@_foreign("PHImageContentMode") public enum PHImageContentMode: Int, Sendable { case aspectFit, aspectFill; public static let `default` = Self.aspectFit }
@_foreign("PHImageRequestOptionsVersion") public enum PHImageRequestOptionsVersion: Int, Sendable { case current, unadjusted, original }
@_foreign("PHImageRequestOptionsDeliveryMode") public enum PHImageRequestOptionsDeliveryMode: Int, Sendable { case opportunistic, highQualityFormat, fastFormat }
@_foreign("PHImageRequestOptionsResizeMode") public enum PHImageRequestOptionsResizeMode: Int, Sendable { case none, fast, exact }
@_foreign("PHVideoRequestOptionsVersion") public enum PHVideoRequestOptionsVersion: Int, Sendable { case current, original }
@_foreign("PHVideoRequestOptionsDeliveryMode") public enum PHVideoRequestOptionsDeliveryMode: Int, Sendable { case automatic, highQualityFormat, mediumQualityFormat, fastFormat }
open class PHImageRequestOptions: NSObject, NSCopying, @unchecked Sendable {
    open var version = PHImageRequestOptionsVersion.current, deliveryMode = PHImageRequestOptionsDeliveryMode.opportunistic, resizeMode = PHImageRequestOptionsResizeMode.fast, normalizedCropRect = CGRect.zero, isNetworkAccessAllowed = false, isSynchronous = false, allowSecondaryDegradedImage = false, progressHandler: PHAssetImageProgressHandler?
    /// For a screen that shows what is brighter than white. This one shows nothing of it.
    open var preferHDR = false, targetHDRHeadroom: CGFloat = 0
    public override init() { super.init() }
    public func copy(with: NSZone? = nil) -> Any { let o = PHImageRequestOptions(); (o.version, o.deliveryMode, o.resizeMode, o.normalizedCropRect, o.isNetworkAccessAllowed, o.isSynchronous, o.progressHandler) = (version, deliveryMode, resizeMode, normalizedCropRect, isNetworkAccessAllowed, isSynchronous, progressHandler); return o }
}
open class PHVideoRequestOptions: NSObject, @unchecked Sendable { open var isNetworkAccessAllowed = false, version = PHVideoRequestOptionsVersion.current, deliveryMode = PHVideoRequestOptionsDeliveryMode.automatic, progressHandler: PHAssetVideoProgressHandler?; public override init() { super.init() } }
open class PHLivePhotoRequestOptions: NSObject, @unchecked Sendable { open var preferHDR = false, deliveryMode = PHImageRequestOptionsDeliveryMode.opportunistic, version = PHImageRequestOptionsVersion.current, isNetworkAccessAllowed = false, progressHandler: PHAssetImageProgressHandler?; public override init() { super.init() } }

open class PHImageManager: NSObject, @unchecked Sendable {
    private static let one = PHImageManager()
    open class func `default`() -> PHImageManager { one }
    public override init() { super.init() }
    private static let state = Mutex<(last: PHImageRequestID, gone: Set<PHImageRequestID>)>((0, []))
    static func next() -> PHImageRequestID { state.withLock { $0.last += 1; return $0.last } }
    private static func isGone(_ i: PHImageRequestID) -> Bool { state.withLock { $0.gone.remove(i) != nil } }
    private let queue = DispatchQueue(label: "com.apple.photos.images", attributes: .concurrent)
    open func cancelImageRequest(_ i: PHImageRequestID) { Self.state.withLock { _ = $0.gone.insert(i) } }

    /// An app may want the one from before the last edit.
    private static func file(_ a: PHAsset, _ o: PHImageRequestOptions?) -> URL { o?.version ?? .current == .current ? a.url : a.original }
    /// The turned picture, at least as large as `size` in the one way and at most in the other. No picture gets larger than it is.
    private static func picture(_ a: PHAsset, _ size: CGSize, _ mode: PHImageContentMode, _ o: PHImageRequestOptions?) -> UIImage? {
        guard a.mediaType == .image else { unready("a picture of a film") }
        guard let source = CGImageSourceCreateWithURL(file(a, o) as CFURL, nil) else { return nil }
        let all = Roll.shared.size(file(a, o), false), w = CGFloat(all.0), h = CGFloat(all.1), whole = size == PHImageManagerMaximumSize || size.width <= 0 || size.height <= 0
        let k = whole || w == 0 || h == 0 ? 1 : min(1, mode == .aspectFill ? max(size.width / w, size.height / h) : min(size.width / w, size.height / h))
        let how: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: Int((max(w, h) * k).rounded(.up))]
        guard var i = CGImageSourceCreateThumbnailAtIndex(source, 0, how as CFDictionary) else { return nil }
        // Only who asks for the exact size gets it, cut out of the middle or where the options say.
        if let o, o.resizeMode == .exact, !whole {
            let c = o.normalizedCropRect, iw = CGFloat(i.width), ih = CGFloat(i.height)
            if c != .zero { i = i.cropping(to: CGRect(x: c.minX * iw, y: c.minY * ih, width: c.width * iw, height: c.height * ih)) ?? i }
            else if mode == .aspectFill { let cw = min(iw, size.width), ch = min(ih, size.height); i = i.cropping(to: CGRect(x: ((iw - cw) / 2).rounded(), y: ((ih - ch) / 2).rounded(), width: cw, height: ch)) ?? i }
        }
        return UIImage(cgImage: i)
    }
    @discardableResult open func requestImage(for a: PHAsset, targetSize: CGSize, contentMode: PHImageContentMode, options o: PHImageRequestOptions?, resultHandler f: @escaping (UIImage?, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
        let id = Self.next()
        func told(_ small: Bool, _ i: UIImage?) -> [AnyHashable: Any] { var d: [AnyHashable: Any] = [PHImageResultIsDegradedKey: small, PHImageResultRequestIDKey: Int(id), PHImageResultIsInCloudKey: false]; if i == nil { d[PHImageErrorKey] = PHPhotosError(.invalidResource) }; return d }
        if o?.isSynchronous == true { let i = Self.picture(a, targetSize, contentMode, o); f(i, told(false, i)); return id }
        nonisolated(unsafe) let f = f
        let o = o?.copy() as? PHImageRequestOptions
        queue.async {
            // First a small one that is there at once, unless only the best is wanted.
            if o?.deliveryMode ?? .opportunistic == .opportunistic, max(targetSize.width, targetSize.height) > 120 || targetSize == PHImageManagerMaximumSize, let i = Self.picture(a, CGSize(width: 120, height: 120), .aspectFit, nil) { DispatchQueue.main.async { f(i, told(true, i)) } }
            let i = Self.picture(a, targetSize, contentMode, o)
            DispatchQueue.main.async { if Self.isGone(id) { f(nil, [PHImageCancelledKey: true, PHImageResultRequestIDKey: Int(id)]) } else { f(i, told(false, i)) } }
        }
        return id
    }
    @discardableResult open func requestImageDataAndOrientation(for a: PHAsset, options o: PHImageRequestOptions?, resultHandler f: @escaping (Data?, String?, CGImagePropertyOrientation, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
        let id = Self.next()
        let u = Self.file(a, o)
        func read() -> (Data?, CGImagePropertyOrientation) { ((try? Data(contentsOf: u)), CGImageSourceCreateWithURL(u as CFURL, nil).flatMap { CGImageSourceCopyPropertiesAtIndex($0, 0, nil) as? [CFString: Any] }.flatMap { $0[kCGImagePropertyOrientation] as? Int }.flatMap { CGImagePropertyOrientation(rawValue: UInt32($0)) } ?? .up) }
        nonisolated(unsafe) let d: [AnyHashable: Any] = [PHImageResultIsDegradedKey: false, PHImageResultRequestIDKey: Int(id), PHImageResultIsInCloudKey: false]
        if o?.isSynchronous == true { let r = read(); f(r.0, a.type.identifier, r.1, d); return id }
        nonisolated(unsafe) let f = f
        queue.async { let r = read(); DispatchQueue.main.async { if Self.isGone(id) { f(nil, nil, .up, [PHImageCancelledKey: true]) } else { f(r.0, a.type.identifier, r.1, d) } } }
        return id
    }
    @discardableResult open func requestAVAsset(forVideo a: PHAsset, options o: PHVideoRequestOptions?, resultHandler f: @escaping (AVAsset?, AVAudioMix?, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
        let id = Self.next()
        nonisolated(unsafe) let f = f
        let u = o?.version == .original ? a.original : a.url
        queue.async { if Self.isGone(id) { f(nil, nil, [PHImageCancelledKey: true]) } else { f(a.mediaType == .video ? AVURLAsset(url: u) : nil, nil, [PHImageResultRequestIDKey: Int(id)]) } }
        return id
    }
    @discardableResult open func requestPlayerItem(forVideo a: PHAsset, options o: PHVideoRequestOptions?, resultHandler f: @escaping (AVPlayerItem?, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
        nonisolated(unsafe) let f = f
        return requestAVAsset(forVideo: a, options: o) { v, _, d in nonisolated(unsafe) let (v, d) = (v, d); DispatchQueue.main.async { f(v.map { AVPlayerItem(asset: $0) }, d) } }
    }
    @discardableResult open func requestLivePhoto(for a: PHAsset, targetSize: CGSize, contentMode: PHImageContentMode, options o: PHLivePhotoRequestOptions?, resultHandler f: @escaping (PHLivePhoto?, [AnyHashable: Any]?) -> Void) -> PHImageRequestID { let id = Self.next(); nonisolated(unsafe) let f = f; DispatchQueue.main.async { f(nil, [PHImageErrorKey: PHPhotosError(.requestNotSupportedForAsset)]) }; return id }
}
/// One that makes pictures ready ahead. Files are on this phone, so there's nothing to gain.
open class PHCachingImageManager: PHImageManager, @unchecked Sendable {
    private static let one = PHCachingImageManager()
    open override class func `default`() -> PHImageManager { one }
    open var allowsCachingHighQualityImages = true
    open func startCachingImages(for a: [PHAsset], targetSize: CGSize, contentMode: PHImageContentMode, options: PHImageRequestOptions?) {}
    open func stopCachingImages(for a: [PHAsset], targetSize: CGSize, contentMode: PHImageContentMode, options: PHImageRequestOptions?) {}
    open func stopCachingImagesForAllAssets() {}
}

// MARK: The files

public typealias PHAssetResourceDataRequestID = Int32
public let PHInvalidAssetResourceDataRequestID: PHAssetResourceDataRequestID = 0
/// One of the files of a picture: what was taken, and once it's edited what an app said of that and what it has made.
open class PHAssetResource: NSObject, @unchecked Sendable {
    public let type: PHAssetResourceType, assetLocalIdentifier: String, originalFilename: String, contentType: UTType, pixelWidth: Int, pixelHeight: Int
    /// A file, or what was written down of an edit
    private let url: URL?, made: Data?
    private init(_ a: PHAsset, _ t: PHAssetResourceType, _ name: String, _ kind: UTType, _ u: URL?, _ d: Data? = nil) {
        (type, assetLocalIdentifier, originalFilename, contentType, url, made) = (t, a.localIdentifier, name, kind, u, d)
        (pixelWidth, pixelHeight) = u.map { Roll.shared.size($0, kind.conforms(to: .movie)) } ?? (0, 0)
    }
    open var uniformTypeIdentifier: String { contentType.identifier }
    open var filename: String? { originalFilename }
    open var dataSize: Int? { made?.count ?? url.flatMap { try? URL(fileURLWithPath: $0.path).resourceValues(forKeys: [.fileSizeKey]).fileSize } }
    func read() throws -> Data { try made ?? Data(contentsOf: url!) }
    open class func assetResources(for a: PHAsset) -> [PHAssetResource] {
        let film = a.mediaType == .video, first = PHAssetResource(a, film ? .video : .photo, a.name, a.type, a.original)
        guard let e = a.note.edit else { return [first] }
        let said = (["adjustmentFormatIdentifier": e.format, "adjustmentFormatVersion": e.version, "adjustmentData": e.data] as [String: Any]) as NSDictionary
        return [first, PHAssetResource(a, .adjustmentData, "Adjustments.plist", .propertyList, nil, try? PropertyListSerialization.data(fromPropertyList: said, format: .binary, options: 0)), PHAssetResource(a, film ? .fullSizeVideo : .fullSizePhoto, film ? "FullSizeRender.mov" : "FullSizeRender.jpg", film ? .quickTimeMovie : .jpeg, a.url)]
    }
    open class func assetResource(forUploadJob: PHAssetResourceUploadJob) -> PHAssetResource? { nil }
}
open class PHAssetResourceRequestOptions: NSObject, @unchecked Sendable { open var isNetworkAccessAllowed = false, progressHandler: PHAssetResourceProgressHandler?; public override init() { super.init() } }
open class PHAssetResourceManager: NSObject, @unchecked Sendable {
    private static let one = PHAssetResourceManager()
    open class func `default`() -> PHAssetResourceManager { one }
    private let queue = DispatchQueue(label: "com.apple.photos.resources")
    @discardableResult open func requestData(for r: PHAssetResource, options: PHAssetResourceRequestOptions?, dataReceivedHandler f: @escaping (Data) -> Void, completionHandler done: @escaping ((any Error)?) -> Void) -> PHAssetResourceDataRequestID {
        nonisolated(unsafe) let (f, done) = (f, done)
        queue.async { do { f(try r.read()); done(nil) } catch { done(PHPhotosError(.missingResource, userInfo: [NSUnderlyingErrorKey: error])) } }
        return PHImageManager.next()
    }
    open func writeData(for r: PHAssetResource, toFile u: URL, options: PHAssetResourceRequestOptions?, completionHandler done: @escaping ((any Error)?) -> Void) { nonisolated(unsafe) let done = done; queue.async { do { try r.read().write(to: u, options: .withoutOverwriting); done(nil) } catch { done(error) } } }
    open func writeData(for r: PHAssetResource, toFile u: URL, options: PHAssetResourceRequestOptions?) async throws { try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in writeData(for: r, toFile: u, options: options) { if let e = $0 { c.resume(throwing: e) } else { c.resume() } } } }
    open func cancelDataRequest(_ i: PHAssetResourceDataRequestID) {}
}

// MARK: Live photos

public typealias PHLivePhotoRequestID = Int32
public let PHLivePhotoRequestIDInvalid: PHLivePhotoRequestID = 0, PHLivePhotoInfoErrorKey = "PHLivePhotoInfoErrorKey", PHLivePhotoInfoIsDegradedKey = "PHLivePhotoInfoIsDegradedKey", PHLivePhotoInfoCancelledKey = "PHLivePhotoInfoCancelledKey"
/// A file says of none that it is one; an app may still put one together, and gets Apple's error for it.
open class PHLivePhoto: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let size: CGSize
    private override init() { size = .zero }
    public class var supportsSecureCoding: Bool { true }
    public required init?(coder: NSCoder) { return nil }
    public func encode(with: NSCoder) {}
    public func copy(with: NSZone? = nil) -> Any { self }
    @discardableResult open class func request(withResourceFileURLs u: [URL], placeholderImage: UIImage?, targetSize: CGSize, contentMode: PHImageContentMode, resultHandler f: @escaping (PHLivePhoto?, [AnyHashable: Any]) -> Void) -> PHLivePhotoRequestID {
        _noted("Live Photos aren't put together")
        nonisolated(unsafe) let f = f
        DispatchQueue.main.async { f(nil, [PHLivePhotoInfoErrorKey: PHPhotosError(.invalidResource)]) }
        return PHImageManager.next()
    }
    open class func cancelRequest(withRequestID i: PHLivePhotoRequestID) {}
}
