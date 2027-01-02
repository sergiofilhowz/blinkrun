@_exported import CoreMedia
@_spi(Modules) @_exported import AVFAudio
@_exported import QuartzCore
@_exported import UniformTypeIdentifiers
@_exported import simd

// Films and sounds. Their headers are read, and a player goes along them by the clock; no sound comes out, and their pictures aren't shown yet.

public let AVFoundationErrorDomain = "AVFoundationErrorDomain"
public struct AVError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("AVError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = AVError; case unknown = -11800, outOfMemory = -11801, sessionNotRunning = -11803, noImageAtTime = -11832, decodeFailed = -11821, mediaServicesWereReset = -11819, exportFailed = -11820, contentIsProtected = -11831, fileFormatNotRecognized = -11828, fileFailedToParse = -11829, decoderNotFound = -11833, formatUnsupported = -11864, invalidSourceMedia = -11822, compositionTrackSegmentsNotContiguous = -11824, decoderTemporarilyUnavailable = -11839, contentIsNotAuthorized = -11835, contentIsUnavailable = -11863, failedToParse = -11853, undecodableMediaData = -11855, incompatibleAsset = -11848, noLongerPlayable = -11867, serverIncorrectlyConfigured = -11850, operationNotSupportedForAsset = -11838, failedToLoadMediaData = -11849, operationInterrupted = -11847, applicationIsNotAuthorized = -11836, mediaDiscontinuity = -11812, sessionWasInterrupted = -11846, unsupportedOutputSettings = -11861, operationNotAllowed = -11862, fileTypeDoesNotSupportSampleReferences = -11854 }
    public static var errorDomain: String { AVFoundationErrorDomain }
    public static let unknown = Code.unknown, decodeFailed = Code.decodeFailed, fileFormatNotRecognized = Code.fileFormatNotRecognized, fileFailedToParse = Code.fileFailedToParse, decoderNotFound = Code.decoderNotFound, invalidSourceMedia = Code.invalidSourceMedia, decoderTemporarilyUnavailable = Code.decoderTemporarilyUnavailable, contentIsNotAuthorized = Code.contentIsNotAuthorized, contentIsUnavailable = Code.contentIsUnavailable, contentIsProtected = Code.contentIsProtected, failedToParse = Code.failedToParse, undecodableMediaData = Code.undecodableMediaData, incompatibleAsset = Code.incompatibleAsset, noLongerPlayable = Code.noLongerPlayable, serverIncorrectlyConfigured = Code.serverIncorrectlyConfigured, operationNotSupportedForAsset = Code.operationNotSupportedForAsset
}

@_foreign public struct AVMediaType: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let video = Self(rawValue: "vide"), audio = Self(rawValue: "soun"), text = Self(rawValue: "text"), subtitle = Self(rawValue: "sbtl") }
@_foreign public struct AVFileType: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let mp4 = Self(rawValue: "public.mpeg-4"), mov = Self(rawValue: "com.apple.quicktime-movie"), m4a = Self(rawValue: "com.apple.m4a-audio"), wav = Self(rawValue: "com.microsoft.waveform-audio"), m4v = Self(rawValue: "com.apple.m4v-video"), mobile3GPP = Self(rawValue: "public.3gpp"), mobile3GPP2 = Self(rawValue: "public.3gpp2"), caf = Self(rawValue: "com.apple.coreaudio-format"), aiff = Self(rawValue: "public.aiff-audio"), aifc = Self(rawValue: "public.aifc-audio"), amr = Self(rawValue: "org.3gpp.adaptive-multi-rate-audio"), mp3 = Self(rawValue: "public.mp3"), au = Self(rawValue: "public.au-audio"), ac3 = Self(rawValue: "public.ac3-audio"), eac3 = Self(rawValue: "public.enhanced-ac3-audio"), jpg = Self(rawValue: "public.jpeg"), dng = Self(rawValue: "com.adobe.raw-image"), heic = Self(rawValue: "public.heic"), avci = Self(rawValue: "public.avci"), heif = Self(rawValue: "public.heif"), tif = Self(rawValue: "public.tiff") }
@_foreign public struct AVLayerVideoGravity: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let resizeAspect = Self(rawValue: "AVLayerVideoGravityResizeAspect"), resizeAspectFill = Self(rawValue: "AVLayerVideoGravityResizeAspectFill"), resize = Self(rawValue: "AVLayerVideoGravityResize") }
/// Something of a file that has to be read first.
public struct AVAsyncProperty<Root, Value>: Sendable { let get: @Sendable (Root) async throws -> Value }
public protocol AVAsynchronousKeyValueLoading {}
extension AVAsynchronousKeyValueLoading {
    public func load<A>(_ a: AVAsyncProperty<Self, A>) async throws -> A { try await a.get(self) }
    public func load<A, B>(_ a: AVAsyncProperty<Self, A>, _ b: AVAsyncProperty<Self, B>) async throws -> (A, B) { (try await a.get(self), try await b.get(self)) }
    public func load<A, B, C>(_ a: AVAsyncProperty<Self, A>, _ b: AVAsyncProperty<Self, B>, _ c: AVAsyncProperty<Self, C>) async throws -> (A, B, C) { (try await a.get(self), try await b.get(self), try await c.get(self)) }
}
extension AVAsyncProperty where Root: AVAsset {
    public static var duration: AVAsyncProperty<Root, CMTime> { .init { try await $0.film().duration } }
    public static var tracks: AVAsyncProperty<Root, [AVAssetTrack]> { .init { try await $0.allTracks() } }
    /// Asked of a file that can't be read, it is no error but the answer.
    public static var isPlayable: AVAsyncProperty<Root, Bool> { .init { a in do { return try await a.film().isPlayable } catch is AVError { return false } } }
    public static var isReadable: AVAsyncProperty<Root, Bool> { isPlayable }
    public static var preferredTransform: AVAsyncProperty<Root, CGAffineTransform> { .init { try await $0.film().tracks.first { $0.type == .video }?.turn ?? .identity } }
}
extension AVAsyncProperty where Root: AVAssetTrack {
    public static var naturalSize: AVAsyncProperty<Root, CGSize> { .init { $0.track.size } }
    public static var formatDescriptions: AVAsyncProperty<Root, [CMFormatDescription]> { .init { t in t.track.format.map { [$0] } ?? [] } }
    public static var nominalFrameRate: AVAsyncProperty<Root, Float> { .init { $0.track.rate } }
    public static var estimatedDataRate: AVAsyncProperty<Root, Float> { .init { $0.track.bits } }
    public static var preferredTransform: AVAsyncProperty<Root, CGAffineTransform> { .init { $0.track.turn } }
    public static var timeRange: AVAsyncProperty<Root, CMTimeRange> { .init { CMTimeRange(start: .zero, duration: $0.track.duration) } }
}
open class AVAssetTrack: NSObject, AVAsynchronousKeyValueLoading, @unchecked Sendable {
    let track: Film.Track
    public var mediaType: AVMediaType { track.type }
    public var trackID: Int32 { track.id }
    open var naturalSize: CGSize { track.size }
    open var preferredTransform: CGAffineTransform { track.turn }
    open var nominalFrameRate: Float { track.rate }
    open var estimatedDataRate: Float { track.bits }
    open var timeRange: CMTimeRange { CMTimeRange(start: .zero, duration: track.duration) }
    init(_ t: Film.Track) { track = t }
}
/// Who makes an asset of a file is given one that knows of it.
public protocol _AssetOfFile {}
extension _AssetOfFile where Self: AVAsset { public init(url: URL) { self = AVURLAsset(url: url, options: nil) as! Self } }
open class AVAsset: NSObject, AVAsynchronousKeyValueLoading, _AssetOfFile, @unchecked Sendable {
    private let lock = NSLock()
    private var reading: Task<Film, any Error>?
    /// What the file says of itself. It is read once.
    func film() async throws -> Film {
        let t = lock.withLock { () -> Task<Film, any Error> in
            if let reading { return reading }
            let t = Task.detached { [self] in try await read() }
            reading = t
            return t
        }
        return try await t.value
    }
    func read() async throws -> Film { unready("an asset that isn't a file") }
    func allTracks() async throws -> [AVAssetTrack] { try await film().tracks.map { AVAssetTrack($0) } }
    open func loadTracks(withMediaType t: AVMediaType) async throws -> [AVAssetTrack] { try await allTracks().filter { $0.mediaType == t } }
    open func cancelLoading() { lock.withLock { reading?.cancel() } }

    // As it was asked before there was `load`: who asks waits until the file is read.
    func read() throws -> Film {
        let done = DispatchSemaphore(value: 0)
        nonisolated(unsafe) var out: Result<Film, any Error> = .failure(AVError(.unknown))
        Task.detached { do { out = .success(try await self.film()) } catch { out = .failure(error) }; done.signal() }
        done.wait()
        return try out.get()
    }
    private func now<T>(_ other: T, _ f: (Film) -> T) -> T { (try? read()).map(f) ?? other }
    open var isReadable: Bool { isPlayable }
    open var duration: CMTime { now(.zero, \.duration) }
    open var tracks: [AVAssetTrack] { now([]) { $0.tracks.map { AVAssetTrack($0) } } }
    open var isPlayable: Bool { now(false, \.isPlayable) }
    open var preferredTransform: CGAffineTransform { tracks.first { $0.mediaType == .video }?.preferredTransform ?? .identity }
    open func tracks(withMediaType t: AVMediaType) -> [AVAssetTrack] { tracks.filter { $0.mediaType == t } }
}
/// `AVAsset(url:)` makes an asset of the other class, which only what a protocol gives to a class can do.
public protocol _OfURL {}
extension AVAsset: _OfURL {}
extension _OfURL where Self: AVAsset { public init(url: URL) { self = AVURLAsset(url: url, options: nil) as! Self } }
open class AVURLAsset: AVAsset, @unchecked Sendable {
    public let url: URL, resourceLoader = AVAssetResourceLoader()
    public init(url: URL, options: [String: Any]?) { self.url = url; super.init() }
    public convenience init(url: URL) { self.init(url: url, options: nil) }
    override func read() async throws -> Film { try await Film.read(FilmBytes(url, resourceLoader)) }
}
public let AVURLAssetPreferPreciseDurationAndTimingKey = "AVURLAssetPreferPreciseDurationAndTimingKey", AVURLAssetOverrideMIMETypeKey = "AVURLAssetOverrideMIMETypeKey"
public protocol AVAssetResourceLoaderDelegate: NSObjectProtocol { func resourceLoader(_ l: AVAssetResourceLoader, shouldWaitForLoadingOfRequestedResource: AVAssetResourceLoadingRequest) -> Bool; func resourceLoader(_ l: AVAssetResourceLoader, didCancel: AVAssetResourceLoadingRequest) }
extension AVAssetResourceLoaderDelegate { public func resourceLoader(_ l: AVAssetResourceLoader, shouldWaitForLoadingOfRequestedResource: AVAssetResourceLoadingRequest) -> Bool { false }; public func resourceLoader(_ l: AVAssetResourceLoader, didCancel: AVAssetResourceLoadingRequest) {} }
public final class AVAssetResourceLoader: NSObject, @unchecked Sendable { public private(set) weak var delegate: (any AVAssetResourceLoaderDelegate)?; public private(set) var delegateQueue: DispatchQueue?; public func setDelegate(_ d: (any AVAssetResourceLoaderDelegate)?, queue: DispatchQueue?) { (delegate, delegateQueue) = (d, queue) } }
public final class AVAssetResourceLoadingContentInformationRequest: NSObject { public var contentType: String?, contentLength: Int64 = 0, isByteRangeAccessSupported = false }
public final class AVAssetResourceLoadingDataRequest: NSObject { public let requestedOffset: Int64, requestedLength: Int, requestsAllDataToEndOfResource: Bool; public private(set) var currentOffset: Int64, given = Data(); init(_ at: Int64, _ n: Int, _ all: Bool) { (requestedOffset, requestedLength, requestsAllDataToEndOfResource, currentOffset) = (at, n, all, at) }; public func respond(with d: Data) { given += d; currentOffset += Int64(d.count) } }
public final class AVAssetResourceLoadingRequest: NSObject, @unchecked Sendable {
    public let request: URLRequest, contentInformationRequest: AVAssetResourceLoadingContentInformationRequest?, dataRequest: AVAssetResourceLoadingDataRequest?
    private let lock = NSLock()
    private var done = false, gone = false, told: (((any Error)?) -> Void)?
    public var isFinished: Bool { lock.withLock { done } }
    public var isCancelled: Bool { lock.withLock { gone } }
    init(_ r: URLRequest, _ i: AVAssetResourceLoadingContentInformationRequest?, _ d: AVAssetResourceLoadingDataRequest?) { (request, contentInformationRequest, dataRequest) = (r, i, d) }
    func whenDone(_ f: @escaping ((any Error)?) -> Void) { lock.withLock { told = f } }
    private func end(_ e: (any Error)?) {
        let f = lock.withLock { () -> (((any Error)?) -> Void)? in defer { (done, told) = (true, nil) }; return told }
        f?(e)
    }
    func cancel() { lock.withLock { gone = true }; end(CancellationError()) }
    public func finishLoading() { end(nil) }
    public func finishLoading(with e: (any Error)?) { end(e ?? URLError(.unknown)) }
}
open class AVAssetImageGenerator: NSObject, @unchecked Sendable {
    @_foreign public enum Result: Int, Sendable { case succeeded, failed, cancelled }
    public let asset: AVAsset
    open var appliesPreferredTrackTransform = false, maximumSize = CGSize.zero, requestedTimeToleranceBefore = CMTime.positiveInfinity, requestedTimeToleranceAfter = CMTime.positiveInfinity
    private let lock = NSLock()
    private var going: [Task<Void, Never>] = []
    public init(asset: AVAsset) { self.asset = asset; super.init() }
    open func image(at: CMTime) async throws -> (image: CGImage, actualTime: CMTime) {
        if try await asset.film().tracks.contains(where: { $0.type == .video }) { unready("a picture of a film") }
        throw AVError(.noImageAtTime)
    }
    open func generateCGImagesAsynchronously(forTimes all: [NSValue], completionHandler f: @escaping AVAssetImageGeneratorCompletionHandler) {
        let t = Task.detached { [self] in
            for one in all {
                let time = one.timeValue
                if Task.isCancelled { f(time, nil, .invalid, .cancelled, nil); continue }
                do { let (image, actual) = try await image(at: time); f(time, image, actual, .succeeded, nil) } catch { f(time, nil, .invalid, .failed, error) }
            }
        }
        lock.withLock { going.append(t) }
    }
    open func copyCGImage(at time: CMTime, actualTime: UnsafeMutablePointer<CMTime>?) throws -> CGImage {
        let done = DispatchSemaphore(value: 0)
        nonisolated(unsafe) var out: Swift.Result<(image: CGImage, actualTime: CMTime), any Error>?
        Task.detached { [self] in do { out = .success(try await image(at: time)) } catch { out = .failure(error) }; done.signal() }
        done.wait()
        let got = try out!.get()
        actualTime?.pointee = got.actualTime
        return got.image
    }
    open func generateCGImageAsynchronously(for t: CMTime, completionHandler f: @escaping @Sendable (CGImage?, CMTime, (any Error)?) -> Void) {
        Task.detached { [self] in do { let (image, actual) = try await image(at: t); f(image, actual, nil) } catch { f(nil, .zero, error) } }
    }
    open func cancelAllCGImageGeneration() { lock.withLock { for t in going { t.cancel() }; going = [] } }
}
public typealias AVAssetImageGeneratorCompletionHandler = @Sendable (CMTime, CGImage?, CMTime, AVAssetImageGenerator.Result, (any Error)?) -> Void
/// Tracks put together from others. Those of other assets can't be put into it yet.
open class AVComposition: AVAsset, @unchecked Sendable {
    override func read() async throws -> Film { .empty }
}
open class AVMutableComposition: AVComposition, @unchecked Sendable {
    open func addMutableTrack(withMediaType t: AVMediaType, preferredTrackID: CMPersistentTrackID) -> AVMutableCompositionTrack? { unready("a track of a composition") }
}
open class AVMutableCompositionTrack: NSObject, @unchecked Sendable {}

@_foreign public enum AVQueuedSampleBufferRenderingStatus: Int, Sendable { case unknown, rendering, failed }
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
@MainActor @preconcurrency open class AVSampleBufferDisplayLayer: CALayer, @unchecked Sendable { open override func paint(into list: DisplayList, scale: CGFloat) { unready("the picture of an AVSampleBufferDisplayLayer") }; public let sampleBufferRenderer = AVSampleBufferVideoRenderer(); open var videoGravity = AVLayerVideoGravity.resizeAspect, preventsDisplaySleepDuringVideoPlayback = true, preventsCapture = false; open var isReadyForDisplay: Bool { sampleBufferRenderer.last != nil } }
@_foreign public enum AVAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }
/// A phone without a camera: an app may ask whether it may use it.
public final class AVCaptureDevice: NSObject, @unchecked Sendable {
    private static func name(_ t: AVMediaType) -> (String, String, String) { t == .audio ? ("microphone", "Allow “%@” to access your microphone?", "NSMicrophoneUsageDescription") : ("camera", "Allow “%@” to access your camera?", "NSCameraUsageDescription") }
    public class func authorizationStatus(for t: AVMediaType) -> AVAuthorizationStatus { switch _Permissions.status(name(t).0) { case .undetermined: .notDetermined; case .denied: .denied; case .granted: .authorized } }
    public class func requestAccess(for t: AVMediaType, completionHandler f: @escaping @Sendable (Bool) -> Void) { let n = name(t); _Permissions.ask(n.0, n.1, reason: n.2, otherwise: false) { yes in DispatchQueue.global().async { f(yes) } } }
    public class func requestAccess(for t: AVMediaType) async -> Bool { await withCheckedContinuation { c in requestAccess(for: t) { c.resume(returning: $0) } } }
}

extension NSValue { public convenience init(time t: CMTime) { self.init(holding: t) }; public var timeValue: CMTime { held as? CMTime ?? .invalid }; public var timeRangeValue: CMTimeRange { held as? CMTimeRange ?? CMTimeRange(start: .invalid, duration: .invalid) }; public static func timeRange(_ r: CMTimeRange) -> NSValue { NSValue(holding: r) } }

// MARK: Films piece by piece, which nobody packs or unpacks here

@_foreign("AVAssetReaderStatus") public enum _ReaderStatus: Int, Sendable { case unknown, reading, completed, failed, cancelled }
open class AVAssetReaderOutput: NSObject {
    open var alwaysCopiesSampleData = true
    open func copyNextSampleBuffer() -> CMSampleBuffer? { nil }
}
open class AVAssetReaderTrackOutput: AVAssetReaderOutput { public let track: AVAssetTrack, outputSettings: [String: Any]?; public init(track: AVAssetTrack, outputSettings: [String: Any]?) { (self.track, self.outputSettings) = (track, outputSettings) } }
open class AVAssetReader: NSObject {
    public typealias Status = _ReaderStatus
    public let asset: AVAsset
    open var status: Status { .unknown }
    open var error: (any Error)? { nil }
    open var timeRange = CMTimeRange(start: .zero, duration: .positiveInfinity)
    open private(set) var outputs: [AVAssetReaderOutput] = []
    public init(asset: AVAsset) throws { self.asset = asset }
    open func canAdd(_ o: AVAssetReaderOutput) -> Bool { true }
    open func add(_ o: AVAssetReaderOutput) { outputs.append(o) }
    open func startReading() -> Bool { unready("a film that is read piece by piece") }
    open func cancelReading() {}
}
@_foreign("AVAssetWriterStatus") public enum _WriterStatus: Int, Sendable { case unknown, writing, completed, failed, cancelled }
open class AVAssetWriterInput: NSObject {
    public let mediaType: AVMediaType, outputSettings: [String: Any]?
    open var expectsMediaDataInRealTime = false, transform = CGAffineTransform.identity
    open var isReadyForMoreMediaData: Bool { false }
    public init(mediaType: AVMediaType, outputSettings: [String: Any]?) { (self.mediaType, self.outputSettings) = (mediaType, outputSettings) }
    open func append(_ b: CMSampleBuffer) -> Bool { false }
    open func markAsFinished() {}
    open func requestMediaDataWhenReady(on: DispatchQueue, using f: @escaping () -> Void) {}
}
open class AVAssetWriterInputPixelBufferAdaptor: NSObject {
    public let assetWriterInput: AVAssetWriterInput, sourcePixelBufferAttributes: [String: Any]?
    open var pixelBufferPool: CVPixelBufferPool? { nil }
    public init(assetWriterInput: AVAssetWriterInput, sourcePixelBufferAttributes: [String: Any]? = nil) { (self.assetWriterInput, self.sourcePixelBufferAttributes) = (assetWriterInput, sourcePixelBufferAttributes) }
    open func append(_ b: CVPixelBuffer, withPresentationTime: CMTime) -> Bool { false }
}
open class AVAssetWriter: NSObject {
    public typealias Status = _WriterStatus
    public let outputURL: URL, outputFileType: AVFileType
    open var status: Status { .unknown }
    open var error: (any Error)? { nil }
    open var shouldOptimizeForNetworkUse = false
    open private(set) var inputs: [AVAssetWriterInput] = []
    public init(outputURL: URL, fileType: AVFileType) throws { (self.outputURL, outputFileType) = (outputURL, fileType) }
    open func canAdd(_ i: AVAssetWriterInput) -> Bool { true }
    open func add(_ i: AVAssetWriterInput) { inputs.append(i) }
    open func startWriting() -> Bool { unready("a film that is written") }
    open func startSession(atSourceTime: CMTime) {}
    open func endSession(atSourceTime: CMTime) {}
    open func finishWriting(completionHandler: @escaping () -> Void) { completionHandler() }
    open func finishWriting() async {}
    open func cancelWriting() {}
}
