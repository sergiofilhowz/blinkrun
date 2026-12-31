@_exported import CoreMedia
@_exported import AVFAudio
@_exported import QuartzCore
@_exported import UniformTypeIdentifiers

// Films. An item knows where it comes from and a player what it was asked; nothing is read or shown yet.

public let AVFoundationErrorDomain = "AVFoundationErrorDomain"
public struct AVError: Error, CustomNSError, Sendable {
    public enum Code: Int, Sendable { case unknown = -11800, outOfMemory = -11801, sessionNotRunning = -11803, noImageAtTime = -11832, decodeFailed = -11821, mediaServicesWereReset = -11819, exportFailed = -11820, contentIsProtected = -11831, fileFormatNotRecognized = -11828, fileFailedToParse = -11829, decoderNotFound = -11833, formatUnsupported = -11864, invalidSourceMedia = -11822, compositionTrackSegmentsNotContiguous = -11824, decoderTemporarilyUnavailable = -11839, contentIsNotAuthorized = -11835, contentIsUnavailable = -11863, failedToParse = -11853, undecodableMediaData = -11855, incompatibleAsset = -11848, noLongerPlayable = -11867, serverIncorrectlyConfigured = -11850, operationNotSupportedForAsset = -11838, failedToLoadMediaData = -11849, operationInterrupted = -11847, applicationIsNotAuthorized = -11836, mediaDiscontinuity = -11812, sessionWasInterrupted = -11846, unsupportedOutputSettings = -11861, operationNotAllowed = -11862, fileTypeDoesNotSupportSampleReferences = -11854 }
    public let code: Code, errorUserInfo: [String: Any]
    public init(_ c: Code, userInfo: [String: Any] = [:]) { (code, errorUserInfo) = (c, userInfo) }
    public static var errorDomain: String { AVFoundationErrorDomain }
    public var errorCode: Int { code.rawValue }
    public static let unknown = Code.unknown, decodeFailed = Code.decodeFailed, fileFormatNotRecognized = Code.fileFormatNotRecognized, fileFailedToParse = Code.fileFailedToParse, decoderNotFound = Code.decoderNotFound, invalidSourceMedia = Code.invalidSourceMedia, decoderTemporarilyUnavailable = Code.decoderTemporarilyUnavailable, contentIsNotAuthorized = Code.contentIsNotAuthorized, contentIsUnavailable = Code.contentIsUnavailable, contentIsProtected = Code.contentIsProtected, failedToParse = Code.failedToParse, undecodableMediaData = Code.undecodableMediaData, incompatibleAsset = Code.incompatibleAsset, noLongerPlayable = Code.noLongerPlayable, serverIncorrectlyConfigured = Code.serverIncorrectlyConfigured, operationNotSupportedForAsset = Code.operationNotSupportedForAsset
}
extension AVError: @unchecked Sendable {}

public struct AVMediaType: Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let video = Self(rawValue: "vide"), audio = Self(rawValue: "soun"), text = Self(rawValue: "text"), subtitle = Self(rawValue: "sbtl") }
public struct AVFileType: Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let mp4 = Self(rawValue: "public.mpeg-4"), mov = Self(rawValue: "com.apple.quicktime-movie"), m4a = Self(rawValue: "com.apple.m4a-audio"), wav = Self(rawValue: "com.microsoft.waveform-audio") }
public struct AVLayerVideoGravity: Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let resizeAspect = Self(rawValue: "AVLayerVideoGravityResizeAspect"), resizeAspectFill = Self(rawValue: "AVLayerVideoGravityResizeAspectFill"), resize = Self(rawValue: "AVLayerVideoGravityResize") }
/// Something of a file that has to be read first.
public struct AVAsyncProperty<Root, Value>: Sendable { let name: String }
public protocol AVAsynchronousKeyValueLoading {}
extension AVAsynchronousKeyValueLoading {
    public func load<A>(_ a: AVAsyncProperty<Self, A>) async throws -> A { unready("reading a film: \(a.name)") }
    public func load<A, B>(_ a: AVAsyncProperty<Self, A>, _ b: AVAsyncProperty<Self, B>) async throws -> (A, B) { unready("reading a film: \(a.name)") }
    public func load<A, B, C>(_ a: AVAsyncProperty<Self, A>, _ b: AVAsyncProperty<Self, B>, _ c: AVAsyncProperty<Self, C>) async throws -> (A, B, C) { unready("reading a film: \(a.name)") }
}
extension AVAsyncProperty where Root: AVAsset {
    public static var duration: AVAsyncProperty<Root, CMTime> { .init(name: "duration") }
    public static var tracks: AVAsyncProperty<Root, [AVAssetTrack]> { .init(name: "tracks") }
    public static var isPlayable: AVAsyncProperty<Root, Bool> { .init(name: "isPlayable") }
    public static var preferredTransform: AVAsyncProperty<Root, CGAffineTransform> { .init(name: "preferredTransform") }
}
extension AVAsyncProperty where Root: AVAssetTrack {
    public static var naturalSize: AVAsyncProperty<Root, CGSize> { .init(name: "naturalSize") }
    public static var formatDescriptions: AVAsyncProperty<Root, [CMFormatDescription]> { .init(name: "formatDescriptions") }
    public static var nominalFrameRate: AVAsyncProperty<Root, Float> { .init(name: "nominalFrameRate") }
    public static var estimatedDataRate: AVAsyncProperty<Root, Float> { .init(name: "estimatedDataRate") }
    public static var preferredTransform: AVAsyncProperty<Root, CGAffineTransform> { .init(name: "preferredTransform") }
}
open class AVAssetTrack: NSObject, AVAsynchronousKeyValueLoading, @unchecked Sendable { public let mediaType: AVMediaType; init(_ t: AVMediaType) { mediaType = t } }
open class AVAsset: NSObject, AVAsynchronousKeyValueLoading, @unchecked Sendable { open func loadTracks(withMediaType: AVMediaType) async throws -> [AVAssetTrack] { unready("reading a film: its tracks") }; open func cancelLoading() {} }
open class AVURLAsset: AVAsset, @unchecked Sendable { public let url: URL; public let resourceLoader = AVAssetResourceLoader(); public init(url: URL, options: [String: Any]? = nil) { self.url = url; super.init() } }
public let AVURLAssetPreferPreciseDurationAndTimingKey = "AVURLAssetPreferPreciseDurationAndTimingKey", AVURLAssetOverrideMIMETypeKey = "AVURLAssetOverrideMIMETypeKey"
public protocol AVAssetResourceLoaderDelegate: NSObjectProtocol { func resourceLoader(_ l: AVAssetResourceLoader, shouldWaitForLoadingOfRequestedResource: AVAssetResourceLoadingRequest) -> Bool; func resourceLoader(_ l: AVAssetResourceLoader, didCancel: AVAssetResourceLoadingRequest) }
extension AVAssetResourceLoaderDelegate { public func resourceLoader(_ l: AVAssetResourceLoader, didCancel: AVAssetResourceLoadingRequest) {} }
public final class AVAssetResourceLoader: NSObject, @unchecked Sendable { public private(set) weak var delegate: (any AVAssetResourceLoaderDelegate)?; public private(set) var delegateQueue: DispatchQueue?; public func setDelegate(_ d: (any AVAssetResourceLoaderDelegate)?, queue: DispatchQueue?) { (delegate, delegateQueue) = (d, queue) } }
public final class AVAssetResourceLoadingContentInformationRequest: NSObject { public var contentType: String?, contentLength: Int64 = 0, isByteRangeAccessSupported = false }
public final class AVAssetResourceLoadingDataRequest: NSObject { public let requestedOffset: Int64, requestedLength: Int, requestsAllDataToEndOfResource: Bool; public private(set) var currentOffset: Int64, given = Data(); init(_ at: Int64, _ n: Int, _ all: Bool) { (requestedOffset, requestedLength, requestsAllDataToEndOfResource, currentOffset) = (at, n, all, at) }; public func respond(with d: Data) { given += d; currentOffset += Int64(d.count) } }
public final class AVAssetResourceLoadingRequest: NSObject { public let request: URLRequest, contentInformationRequest: AVAssetResourceLoadingContentInformationRequest?, dataRequest: AVAssetResourceLoadingDataRequest?; public private(set) var isFinished = false, isCancelled = false, error: (any Error)?; init(_ r: URLRequest, _ i: AVAssetResourceLoadingContentInformationRequest?, _ d: AVAssetResourceLoadingDataRequest?) { (request, contentInformationRequest, dataRequest) = (r, i, d) }; public func finishLoading() { isFinished = true }; public func finishLoading(with e: (any Error)?) { isFinished = true; error = e } }
public final class AVAssetImageGenerator: NSObject, @unchecked Sendable { public var appliesPreferredTrackTransform = false, maximumSize = CGSize.zero, requestedTimeToleranceBefore = CMTime.positiveInfinity, requestedTimeToleranceAfter = CMTime.positiveInfinity; public init(asset: AVAsset) { super.init() }; public func image(at: CMTime) async throws -> (image: CGImage, actualTime: CMTime) { unready("a picture of a film") }; public func cancelAllCGImageGeneration() {} }

public final class AVPlayerItemErrorLogEvent: NSObject { public let errorStatusCode = 0, errorDomain = "", errorComment: String? = nil }
public final class AVPlayerItemErrorLog: NSObject { public let events: [AVPlayerItemErrorLogEvent] = [] }
public let AVPlayerItemFailedToPlayToEndTimeErrorKey = "AVPlayerItemFailedToPlayToEndTimeErrorKey"
open class AVPlayerItem: NSObject, KeyValueObserving, @unchecked Sendable {
    public enum Status: Int, Sendable { case unknown, readyToPlay, failed }
    public let asset: AVAsset, watchers = KeyWatchers()
    public init(asset: AVAsset) { self.asset = asset }
    public convenience init(url: URL) { self.init(asset: AVURLAsset(url: url)) }
    open var status: Status { .unknown }
    open var error: (any Error)? { nil }
    open var duration: CMTime { .indefinite }
    open var presentationSize: CGSize { .zero }
    open var loadedTimeRanges: [NSValue] { [] }
    open var isPlaybackLikelyToKeepUp: Bool { false }
    open var isPlaybackBufferEmpty: Bool { true }
    open var preferredForwardBufferDuration: TimeInterval = 0
    open var audioTimePitchAlgorithm = AVAudioTimePitchAlgorithm.timeDomain
    open func currentTime() -> CMTime { .zero }
    open func errorLog() -> AVPlayerItemErrorLog? { nil }
    public static let didPlayToEndTimeNotification = Notification.Name("AVPlayerItemDidPlayToEndTimeNotification"), failedToPlayToEndTimeNotification = Notification.Name("AVPlayerItemFailedToPlayToEndTimeNotification"), playbackStalledNotification = Notification.Name("AVPlayerItemPlaybackStalledNotification"), newErrorLogEntryNotification = Notification.Name("AVPlayerItemNewErrorLogEntryNotification")
}
public struct AVAudioTimePitchAlgorithm: Hashable, Sendable { public let rawValue: String; public static let timeDomain = Self(rawValue: "TimeDomain"), spectral = Self(rawValue: "Spectral"), varispeed = Self(rawValue: "Varispeed") }
@MainActor open class AVPlayer: NSObject, KeyValueObserving {
    public enum TimeControlStatus: Int, Sendable { case paused, waitingToPlayAtSpecifiedRate, playing }
    public enum Status: Int, Sendable { case unknown, readyToPlay, failed }
    public enum ActionAtItemEnd: Int, Sendable { case advance, pause, none }
    public struct WaitingReason: Hashable, Sendable { public let rawValue: String; public static let toMinimizeStalls = Self(rawValue: "AVPlayerWaitingToMinimizeStallsReason"), noItemToPlay = Self(rawValue: "AVPlayerWaitingWithNoItemToPlayReason"), evaluatingBufferingRate = Self(rawValue: "AVPlayerWaitingWhileEvaluatingBufferingRateReason") }
    public nonisolated let watchers = KeyWatchers()
    @MainActor public override init() { super.init() }
    public init(playerItem: AVPlayerItem?) { currentItem = playerItem; super.init() }
    public convenience init(url: URL) { self.init(playerItem: AVPlayerItem(url: url)) }
    open private(set) var currentItem: AVPlayerItem? { didSet { changed(\AVPlayer.currentItem, from: oldValue, to: currentItem) } }
    open func replaceCurrentItem(with i: AVPlayerItem?) { currentItem = i }
    open private(set) var timeControlStatus = TimeControlStatus.paused { didSet { changed(\AVPlayer.timeControlStatus, from: oldValue, to: timeControlStatus) } }
    open var rate: Float = 0 { didSet { if rate != 0, currentItem != nil { unready("playing a film") as Void } } }
    open var defaultRate: Float = 1, volume: Float = 1, isMuted = false, actionAtItemEnd = ActionAtItemEnd.pause, automaticallyWaitsToMinimizeStalling = true, allowsExternalPlayback = true, preventsDisplaySleepDuringVideoPlayback = true
    open var status: Status { .unknown }
    open var error: (any Error)? { nil }
    open var reasonForWaitingToPlay: WaitingReason? { nil }
    open func play() { rate = defaultRate }
    open func pause() { rate = 0 }
    open func playImmediately(atRate r: Float) { rate = r }
    open func currentTime() -> CMTime { .zero }
    open func seek(to: CMTime) { if currentItem != nil { unready("playing a film") as Void } }
    open func seek(to: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime) { seek(to: to) }
    open func seek(to t: CMTime, completionHandler: @escaping (Bool) -> Void) { seek(to: t); completionHandler(true) }
    open func seek(to t: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime, completionHandler: @escaping (Bool) -> Void) { seek(to: t); completionHandler(true) }
    @discardableResult open func seek(to t: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime) async -> Bool { seek(to: t) as Void; return true }
    /// Called while it plays, so not at all yet.
    open func addPeriodicTimeObserver(forInterval: CMTime, queue: DispatchQueue?, using: @escaping @Sendable (CMTime) -> Void) -> Any { NSObject() }
    open func removeTimeObserver(_ o: Any) {}
}
@MainActor @preconcurrency open class AVPlayerLayer: CALayer, @unchecked Sendable { open var player: AVPlayer?, videoGravity = AVLayerVideoGravity.resizeAspect; open var isReadyForDisplay: Bool { false }; open var videoRect: CGRect { .zero } }
public enum AVQueuedSampleBufferRenderingStatus: Int, Sendable { case unknown, rendering, failed }
open class AVSampleBufferVideoRenderer: NSObject, @unchecked Sendable {
    /// The last picture it was given.
    public private(set) var last: CMSampleBuffer?
    open var status: AVQueuedSampleBufferRenderingStatus { last == nil ? .unknown : .rendering }
    open var error: (any Error)? { nil }
    open var isReadyForMoreMediaData: Bool { true }
    open var requiresFlushToResumeDecoding: Bool { false }
    open func enqueue(_ s: CMSampleBuffer) { last = s }
    open func flush() {}
    open func flush(removingDisplayedImage: Bool, completionHandler: (() -> Void)? = nil) { if removingDisplayedImage { last = nil }; completionHandler?() }
    open func displayedPixelBuffer() -> CVPixelBuffer? { last?.imageBuffer }
    open func copyDisplayedPixelBuffer() -> CVPixelBuffer? { last?.imageBuffer }
}
@MainActor @preconcurrency open class AVSampleBufferDisplayLayer: CALayer, @unchecked Sendable { public let sampleBufferRenderer = AVSampleBufferVideoRenderer(); open var videoGravity = AVLayerVideoGravity.resizeAspect, preventsDisplaySleepDuringVideoPlayback = true, preventsCapture = false; open var isReadyForDisplay: Bool { sampleBufferRenderer.last != nil } }
public enum AVAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }
public final class AVCaptureDevice: NSObject, @unchecked Sendable { public class func authorizationStatus(for: AVMediaType) -> AVAuthorizationStatus { .notDetermined }; public class func requestAccess(for: AVMediaType) async -> Bool { false } }

/// A stretch of a film, in the box that Objective-C carries it in.
public final class TimeRangeValue: NSValue, @unchecked Sendable { let range: CMTimeRange; init(_ r: CMTimeRange) { range = r; super.init(bytes: [r], objCType: "{CMTimeRange}") }; public required init(bytes: UnsafeRawPointer, objCType: UnsafePointer<Int8>) { unready("a value out of bytes") }; public required init?(coder: NSCoder) { unready("a value out of an archive") } }
extension NSValue { public var timeRangeValue: CMTimeRange { (self as? TimeRangeValue)?.range ?? CMTimeRange() }; public static func timeRange(_ r: CMTimeRange) -> NSValue { TimeRangeValue(r) } }
