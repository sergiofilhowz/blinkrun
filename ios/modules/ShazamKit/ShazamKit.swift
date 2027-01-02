@_exported import AVFAudio
@_exported import Foundation

// Which song is heard. Apple's prints of sounds aren't published: a catalogue can be put together and asked what it has, and what would listen says that it can't.

public let SHErrorDomain = "com.apple.ShazamKit"
public struct SHError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { SHErrorDomain }
    @_foreign("SHErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = SHError; case invalidAudioFormat = 100, audioDiscontinuity, signatureInvalid = 200, signatureDurationInvalid, matchAttemptFailed, customCatalogInvalid = 300, customCatalogInvalidURL, mediaLibrarySyncFailed = 400, internalError = 500, mediaItemFetchFailed = 600 }
}
public struct SHMediaItemProperty: RawRepresentable, Hashable, Sendable {
    public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ s: String) { rawValue = s }
    public static let shazamID = Self("sh_shazamID"), title = Self("sh_title"), subtitle = Self("sh_subtitle"), artist = Self("sh_artist"), webURL = Self("sh_webURL"), appleMusicID = Self("sh_appleMusicID"), appleMusicURL = Self("sh_appleMusicURL"), artworkURL = Self("sh_artworkURL"), videoURL = Self("sh_videoURL"), explicitContent = Self("sh_explicitContent"), genres = Self("sh_genres"), ISRC = Self("sh_isrc"), matchOffset = Self("sh_matchOffset"), frequencySkew = Self("sh_frequencySkew"), timeRanges = Self("sh_timeRanges"), frequencySkewRanges = Self("sh_frequencySkewRanges"), creationDate = Self("sh_creationDate"), confidence = Self("sh_confidence")
}
open class SHMediaItem: NSObject, @unchecked Sendable {
    public typealias Property = SHMediaItemProperty
    let all: [SHMediaItemProperty: Any]
    public init(properties p: [SHMediaItemProperty: Any]) { all = p }
    open subscript(p: SHMediaItemProperty) -> Any? { all[p] }
    open func value(forProperty p: SHMediaItemProperty) -> Any? { all[p] }
    open var shazamID: String? { all[.shazamID] as? String }
    open var title: String? { all[.title] as? String }
    open var subtitle: String? { all[.subtitle] as? String }
    open var artist: String? { all[.artist] as? String }
    open var genres: [String] { all[.genres] as? [String] ?? [] }
    open var appleMusicID: String? { all[.appleMusicID] as? String }
    open var appleMusicURL: URL? { all[.appleMusicURL] as? URL }
    open var webURL: URL? { all[.webURL] as? URL }
    open var artworkURL: URL? { all[.artworkURL] as? URL }
    open var videoURL: URL? { all[.videoURL] as? URL }
    open var explicitContent: Bool { all[.explicitContent] as? Bool ?? false }
    open var isrc: String? { all[.ISRC] as? String }
    open var id: UUID { UUID() }
}
open class SHMatchedMediaItem: SHMediaItem, @unchecked Sendable { open var frequencySkew: Float { all[.frequencySkew] as? Float ?? 0 }; open var matchOffset: TimeInterval { all[.matchOffset] as? TimeInterval ?? 0 }; open var predictedCurrentMatchOffset: TimeInterval { matchOffset }; open var confidence: Float { all[.confidence] as? Float ?? 0 } }
open class SHSignature: NSObject, @unchecked Sendable {
    public let dataRepresentation: Data
    open var duration: TimeInterval { 0 }
    public init(dataRepresentation d: Data) throws { guard d.count > 48 else { throw SHError(.signatureInvalid) }; dataRepresentation = d }
}
open class SHSignatureGenerator: NSObject, @unchecked Sendable {
    public override init() {}
    open func append(_ b: AVAudioPCMBuffer, at t: AVAudioTime?) throws { unready("ShazamKit: the print of a sound") }
    open func signature() -> SHSignature { unready("ShazamKit: the print of a sound") }
}
open class SHCatalog: NSObject, @unchecked Sendable { override init() {}; open var minimumQuerySignatureDuration: TimeInterval { 1 }; open var maximumQuerySignatureDuration: TimeInterval { 12 } }
open class SHCustomCatalog: SHCatalog, @unchecked Sendable {
    public override init() { super.init() }
    private var all: [(SHSignature, [SHMediaItem])] = []
    open func addReferenceSignature(_ s: SHSignature, representing i: [SHMediaItem]) throws { all.append((s, i)) }
    open func add(from u: URL) throws { unready("ShazamKit: a catalogue in a file") }
    open func write(to u: URL) throws { unready("ShazamKit: a catalogue in a file") }
}
open class SHMatch: NSObject, @unchecked Sendable { public let mediaItems: [SHMatchedMediaItem], querySignature: SHSignature; init(_ i: [SHMatchedMediaItem], _ s: SHSignature) { (mediaItems, querySignature) = (i, s) } }
public protocol SHSessionDelegate: NSObjectProtocol { func session(_ s: SHSession, didFind: SHMatch); func session(_ s: SHSession, didNotFindMatchFor: SHSignature, error: (any Error)?) }
extension SHSessionDelegate { public func session(_ s: SHSession, didFind: SHMatch) {}; public func session(_ s: SHSession, didNotFindMatchFor: SHSignature, error: (any Error)?) {} }
open class SHSession: NSObject, @unchecked Sendable {
    public let catalog: SHCatalog
    open weak var delegate: (any SHSessionDelegate)?
    public override init() { catalog = SHCatalog() }
    public init(catalog c: SHCatalog) { catalog = c }
    public enum Result: @unchecked Sendable { case match(SHMatch), noMatch(SHSignature), error(any Error, SHSignature) }
    open func matchStreamingBuffer(_ b: AVAudioPCMBuffer, at t: AVAudioTime?) { unready("ShazamKit: which song is heard") }
    open func match(_ s: SHSignature) { let e = SHError(.matchAttemptFailed); DispatchQueue.main.async { self.delegate?.session(self, didNotFindMatchFor: s, error: e) } }
    open func result(from s: SHSignature) async -> Result { .error(SHError(.matchAttemptFailed), s) }
}
public final class SHManagedSession: @unchecked Sendable {
    public enum State: Equatable, Sendable { case idle, prerecording, matching }
    public var state: State { .idle }
    public init() {}
    public init<C: SHCatalog>(catalog c: C) {}
    public func prepare() async {}
    public func result() async -> SHSession.Result { unready("ShazamKit: which song is heard") }
    public func cancel() {}
}
open class SHMediaLibrary: NSObject, @unchecked Sendable { public static let `default` = SHMediaLibrary(); private override init() {}; open func add(_ i: [SHMediaItem], completionHandler f: @escaping ((any Error)?) -> Void) { f(SHError(.mediaLibrarySyncFailed)) }; open func add(_ i: [SHMediaItem]) async throws { throw SHError(.mediaLibrarySyncFailed) } }
