import CoreImage
import CoreMedia
@_exported import ExtensionFoundation
import Foundation
import UIKit
import UniformTypeIdentifiers

// What else is said of a picture, and what needs an account, a camera of this year or a picture that moves.

extension PHAsset {
    @_foreign("PHAssetPlaybackStyle") public enum PlaybackStyle: Int, Sendable { case unsupported, image, imageAnimated, livePhoto, video, videoLooping }
    @_foreign("PHAssetPlaybackVariation") public enum PlaybackVariation: Int, Sendable { case none, autoloop, mirror, longExposure }
    @_foreign("PHAssetAdjustmentsState") public enum AdjustmentsState: Int, Sendable { case none, cameraAutoAdjusted, userAdjusted }
    @_foreign("PHAssetRating") public enum Rating: Int, Sendable { case unset, one, two, three, four, five }
    @_foreign("PHAssetOriginalResourceChoice") public enum OriginalResourceChoice: Int, Sendable { case compressed, raw }
    public var contentType: UTType { type }
    public var extendedMetadata: PHAssetExtendedMetadata { PHAssetExtendedMetadata(self) }
    public var rating: Rating { note.stars.flatMap(Rating.init) ?? .unset }
    /// A file says of none that it is one of a burst.
    public var burstSelectionTypes: PHAssetBurstSelectionType { [] }
    public var adjustmentTimestamp: Date? { note.edit?.at }
    public var adjustmentsState: AdjustmentsState { note.edit == nil ? .none : .userAdjusted }
    public var originalResourceChoice: OriginalResourceChoice { type.conforms(to: .rawImage) ? .raw : .compressed }
    public var playbackVariation: PlaybackVariation { .none }
    public class func fetchAssets(withBurstIdentifier i: String, options o: PHFetchOptions?) -> PHFetchResult<PHAsset> { found(o) { $0.burstIdentifier == i } }
}
@_foreign("PHAssetBurstSelectionType") public struct PHAssetBurstSelectionType: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let autoPick = Self(rawValue: 1), userPick = Self(rawValue: 2) }
open class PHAssetExtendedMetadata: NSObject, @unchecked Sendable {
    public let caption: String?, keywords: [String], originalFilename: String?, timeZone: TimeZone?
    init(_ a: PHAsset) { (caption, keywords, originalFilename, timeZone) = (a.note.caption, a.note.words ?? [], a.name, nil) }
}

// MARK: Pictures that move

public typealias PHLivePhotoFrameProcessingBlock = (any PHLivePhotoFrame, NSErrorPointer) -> CIImage?
@_foreign("PHLivePhotoFrameType") public enum PHLivePhotoFrameType: Int, Sendable { case photo, video }
public protocol PHLivePhotoFrame { var image: CIImage { get }; var time: CMTime { get }; var type: PHLivePhotoFrameType { get }; var renderScale: CGFloat { get } }
public struct PHLivePhotoEditingOption: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let shouldRenderAtPlaybackTime = Self(rawValue: "PHLivePhotoShouldRenderAtPlaybackTime") }
/// No file here is such a picture, and one that isn't has nothing to edit in this way.
open class PHLivePhotoEditingContext: NSObject, @unchecked Sendable {
    public init?(livePhotoEditingInput i: PHContentEditingInput) { guard i.livePhoto != nil else { return nil }; unready("the frames of a Live Photo") }
    open var frameProcessor: PHLivePhotoFrameProcessingBlock?, audioVolume: Float = 1
    open var fullSizeImage: CIImage { unready("the frames of a Live Photo") }
    open var duration: CMTime { .zero }
    open var photoTime: CMTime { .zero }
    open var orientation: CGImagePropertyOrientation { .up }
    open func prepareLivePhotoForPlayback(withTargetSize: CGSize, options: [String: Any]? = nil, completionHandler f: @escaping @Sendable (PHLivePhoto?, (any Error)?) -> Void) { unready("the frames of a Live Photo") }
    open func saveLivePhoto(to o: PHContentEditingOutput, options: [String: Any]? = nil, completionHandler f: @escaping @Sendable (Bool, (any Error)?) -> Void) { unready("the frames of a Live Photo") }
    open func cancel() {}
}

// MARK: Pictures of Apple's reference

open class PHReferenceImageInfo: NSObject, @unchecked Sendable {
    public init(asset: PHAsset) {}
    public init(fileURL: URL) {}
    open var imageContainsReferenceImageData: Bool { _noted("whether a picture is an Apple Reference Image isn't read from its file: none is"); return false }
}

// MARK: Sending pictures away while the app sleeps

open class PHAssetResourceUploadJob: PHObject, @unchecked Sendable {
    @_foreign("PHAssetResourceUploadJobAction") public enum Action: Int, Sendable { case acknowledge = 1, retry, process }
    @_foreign("PHAssetResourceUploadJobType") public enum `Type`: Int16, Sendable { case upload, downloadOnly }
    @_foreign("PHAssetResourceUploadJobState") public enum State: Int, Sendable { case registered = 1, pending, failed, succeeded, cancelled }
    open class var jobLimit: Int { 1000 }
    /// None is ever made here.
    open class func fetchJobs(action: Action, options: PHFetchOptions?) -> PHFetchResult<PHAssetResourceUploadJob> { PHFetchResult([]) }
    open var type: `Type` { .upload }
    open var destination: URLRequest { unready("uploads of photos in the background") }
    open var resource: PHAssetResource { unready("uploads of photos in the background") }
    open var state: State { .registered }
    open var error: (any Error)? { nil }
    open var responseHeaderFields: [String: String]? { nil }
}
open class PHAssetResourceUploadJobChangeRequest: PHChangeRequest, @unchecked Sendable {
    public convenience init?(for: PHAssetResourceUploadJob) { return nil }
    public convenience init?(forUploadJob: PHAssetResourceUploadJob) { return nil }
    open class func creationRequestForJob(destination: URLRequest, resource: PHAssetResource) -> Self { unready("uploads of photos in the background") }
    open class func creationRequestForDownloadJob(resource: PHAssetResource) -> Self { unready("downloads of photos in the background") }
    open class func createJob(destination: URLRequest, resource: PHAssetResource) { unready("uploads of photos in the background") }
    open func acknowledge() {}
    open func retry(destination: URLRequest?) {}
    open func cancel() {}
    open var placeholderForCreatedAssetResourceUploadJob: PHObjectPlaceholder? { nil }
}
open class PHAssetResourceUploadJobOptions: NSObject, NSCopying, @unchecked Sendable {
    open var preventsExpensiveNetworkAccess = false
    public override init() { super.init() }
    public func copy(with: NSZone? = nil) -> Any { let o = PHAssetResourceUploadJobOptions(); o.preventsExpensiveNetworkAccess = preventsExpensiveNetworkAccess; return o }
}
/// What an extension of the app is asked for when there is time. Only the app runs here.
public protocol PHBackgroundResourceUploadJobExtension: AppExtension { func processJobs() async -> PHBackgroundResourceUploadProcessingResult; func willTerminate() async }
@_foreign("PHBackgroundResourceUploadProcessingResult") public enum PHBackgroundResourceUploadProcessingResult: Int, Sendable { case undefined, failure, processing, completed }
extension PHPhotoLibrary {
    public var uploadJobExtensionEnabled: Bool { false }
    public var uploadJobExtensionOptions: PHAssetResourceUploadJobOptions? { nil }
    public func setUploadJobExtensionEnabled(_ on: Bool) throws { if on { unready("uploads of photos in the background") } }
    public func enableUploadJobExtension(with: PHAssetResourceUploadJobOptions?) throws { unready("uploads of photos in the background") }
    public func disableUploadJobExtension() throws {}
    public func setUploadJobExtensionOptions(_ o: PHAssetResourceUploadJobOptions) throws { unready("uploads of photos in the background") }
}
