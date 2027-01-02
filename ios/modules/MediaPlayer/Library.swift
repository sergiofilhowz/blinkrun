import AVFoundation
import Foundation
import UIKit

// The person's music, of which a simulator has none: every question finds nothing.

public let MPMediaItemPropertyPersistentID = "persistentID", MPMediaItemPropertyMediaType = "mediaType", MPMediaItemPropertyTitle = "title", MPMediaItemPropertyAlbumTitle = "albumTitle", MPMediaItemPropertyAlbumPersistentID = "albumPID", MPMediaItemPropertyArtist = "artist", MPMediaItemPropertyArtistPersistentID = "artistPID", MPMediaItemPropertyAlbumArtist = "albumArtist", MPMediaItemPropertyAlbumArtistPersistentID = "albumArtistPID", MPMediaItemPropertyGenre = "genre", MPMediaItemPropertyGenrePersistentID = "genrePID", MPMediaItemPropertyComposer = "composer", MPMediaItemPropertyComposerPersistentID = "composerPID", MPMediaItemPropertyPlaybackDuration = "playbackDuration", MPMediaItemPropertyAlbumTrackNumber = "albumTrackNumber", MPMediaItemPropertyAlbumTrackCount = "albumTrackCount", MPMediaItemPropertyDiscNumber = "discNumber", MPMediaItemPropertyDiscCount = "discCount", MPMediaItemPropertyArtwork = "artwork", MPMediaItemPropertyIsExplicit = "isExplicit", MPMediaItemPropertyLyrics = "lyrics", MPMediaItemPropertyIsCompilation = "isCompilation", MPMediaItemPropertyReleaseDate = "releaseDate", MPMediaItemPropertyBeatsPerMinute = "beatsPerMinute", MPMediaItemPropertyComments = "comments", MPMediaItemPropertyAssetURL = "assetURL", MPMediaItemPropertyIsCloudItem = "isCloudItem", MPMediaItemPropertyHasProtectedAsset = "hasProtectedAsset", MPMediaItemPropertyPodcastTitle = "podcastTitle", MPMediaItemPropertyPodcastPersistentID = "podcastPID", MPMediaItemPropertyPlayCount = "playCount", MPMediaItemPropertySkipCount = "skipCount", MPMediaItemPropertyRating = "rating", MPMediaItemPropertyLastPlayedDate = "lastPlayedDate", MPMediaItemPropertyUserGrouping = "userGrouping", MPMediaItemPropertyBookmarkTime = "bookmarkTime", MPMediaItemPropertyDateAdded = "dateAdded", MPMediaItemPropertyPlaybackStoreID = "playbackStoreID", MPMediaItemPropertyIsPreorder = "isPreorder"
public let MPMediaPlaylistPropertyPersistentID = "playlistPersistentID", MPMediaPlaylistPropertyCloudGlobalID = "cloudGlobalID", MPMediaPlaylistPropertyName = "name", MPMediaPlaylistPropertyPlaylistAttributes = "playlistAttributes", MPMediaPlaylistPropertySeedItems = "seedItems", MPMediaPlaylistPropertyDescriptionText = "descriptionInfo", MPMediaPlaylistPropertyAuthorDisplayName = "externalVendorDisplayName", MPMediaEntityPropertyPersistentID = "persistentID"
public let MPErrorDomain = "MPErrorDomain"
public struct MPError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("MPErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = MPError; case unknown, permissionDenied, cloudServiceCapabilityMissing, networkConnectionFailed, notFound, notSupported, cancelled, requestTimedOut }
    public static var errorDomain: String { MPErrorDomain }
    public static var unknown: Code { .unknown }; public static var permissionDenied: Code { .permissionDenied }; public static var cloudServiceCapabilityMissing: Code { .cloudServiceCapabilityMissing }; public static var networkConnectionFailed: Code { .networkConnectionFailed }
    public static var notFound: Code { .notFound }; public static var notSupported: Code { .notSupported }; public static var cancelled: Code { .cancelled }; public static var requestTimedOut: Code { .requestTimedOut }
}
public typealias MPMediaEntityPersistentID = UInt64
public struct MPMediaType: OptionSet, Hashable, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let music = Self(rawValue: 1), podcast = Self(rawValue: 2), audioBook = Self(rawValue: 4), audioITunesU = Self(rawValue: 8), anyAudio = Self(rawValue: 0xFF), movie = Self(rawValue: 1 << 8), tvShow = Self(rawValue: 1 << 9), videoPodcast = Self(rawValue: 1 << 10), musicVideo = Self(rawValue: 1 << 11), videoITunesU = Self(rawValue: 1 << 12), homeVideo = Self(rawValue: 1 << 13), anyVideo = Self(rawValue: 0xFF00), any = Self(rawValue: .max)
}
@_foreign public enum MPMediaGrouping: Int, Sendable { case title, album, artist, albumArtist, composer, genre, playlist, podcastTitle }
@_foreign public enum MPMediaPredicateComparison: Int, Sendable { case equalTo, contains }
@_foreign public enum MPMediaLibraryAuthorizationStatus: Int, Sendable { case notDetermined, denied, restricted, authorized }
public struct MPMediaPlaylistAttribute: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let onTheGo = Self(rawValue: 1), smart = Self(rawValue: 2), genius = Self(rawValue: 4) }

open class MPMediaEntity: NSObject, NSSecureCoding, @unchecked Sendable {
    open class var supportsSecureCoding: Bool { true }
    override init() { super.init() }
    public required init?(coder c: NSCoder) { nil }
    open func encode(with c: NSCoder) {}
    open class func canFilter(byProperty p: String) -> Bool { ![MPMediaItemPropertyPlaybackDuration, MPMediaItemPropertyArtwork, MPMediaItemPropertyLyrics, MPMediaItemPropertyReleaseDate, MPMediaItemPropertyBeatsPerMinute, MPMediaItemPropertyComments].contains(p) }
    open func enumerateValues(forProperties p: Set<String>, using f: (String, Any, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); for one in p { if let v = value(forProperty: one) { f(one, v, &stop); if stop.boolValue { return } } } }
    open func value(forProperty p: String) -> Any? { nil }
    open var persistentID: MPMediaEntityPersistentID { value(forProperty: MPMediaEntityPropertyPersistentID) as? UInt64 ?? 0 }
    open subscript(_ key: Any) -> Any? { (key as? String).flatMap { value(forProperty: $0) } }
}
/// One that the app makes itself knows nothing of itself.
open class MPMediaItem: MPMediaEntity, @unchecked Sendable {
    public override init() { super.init() }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open class func persistentIDProperty(forGroupingType g: MPMediaGrouping) -> String { switch g { case .title: MPMediaItemPropertyPersistentID; case .album: MPMediaItemPropertyAlbumPersistentID; case .artist: MPMediaItemPropertyArtistPersistentID; case .albumArtist: MPMediaItemPropertyAlbumArtistPersistentID; case .composer: MPMediaItemPropertyComposerPersistentID; case .genre: MPMediaItemPropertyGenrePersistentID; case .playlist: MPMediaPlaylistPropertyPersistentID; case .podcastTitle: MPMediaItemPropertyPodcastPersistentID } }
    open class func titleProperty(forGroupingType g: MPMediaGrouping) -> String { switch g { case .title: MPMediaItemPropertyTitle; case .album: MPMediaItemPropertyAlbumTitle; case .artist: MPMediaItemPropertyArtist; case .albumArtist: MPMediaItemPropertyAlbumArtist; case .composer: MPMediaItemPropertyComposer; case .genre: MPMediaItemPropertyGenre; case .playlist: MPMediaPlaylistPropertyName; case .podcastTitle: MPMediaItemPropertyPodcastTitle } }
    private func of<T>(_ p: String) -> T? { value(forProperty: p) as? T }
    private func number(_ p: String) -> Int { (value(forProperty: p) as? NSNumber)?.intValue ?? 0 }
    open var mediaType: MPMediaType { MPMediaType(rawValue: UInt(number(MPMediaItemPropertyMediaType))) }
    open var title: String? { of(MPMediaItemPropertyTitle) }
    open var albumTitle: String? { of(MPMediaItemPropertyAlbumTitle) }
    open var albumPersistentID: UInt64 { of(MPMediaItemPropertyAlbumPersistentID) ?? 0 }
    open var artist: String? { of(MPMediaItemPropertyArtist) }
    open var artistPersistentID: UInt64 { of(MPMediaItemPropertyArtistPersistentID) ?? 0 }
    open var albumArtist: String? { of(MPMediaItemPropertyAlbumArtist) }
    open var albumArtistPersistentID: UInt64 { of(MPMediaItemPropertyAlbumArtistPersistentID) ?? 0 }
    open var genre: String? { of(MPMediaItemPropertyGenre) }
    open var genrePersistentID: UInt64 { of(MPMediaItemPropertyGenrePersistentID) ?? 0 }
    open var composer: String? { of(MPMediaItemPropertyComposer) }
    open var composerPersistentID: UInt64 { of(MPMediaItemPropertyComposerPersistentID) ?? 0 }
    open var playbackDuration: TimeInterval { of(MPMediaItemPropertyPlaybackDuration) ?? 0 }
    open var albumTrackNumber: Int { number(MPMediaItemPropertyAlbumTrackNumber) }
    open var albumTrackCount: Int { number(MPMediaItemPropertyAlbumTrackCount) }
    open var discNumber: Int { number(MPMediaItemPropertyDiscNumber) }
    open var discCount: Int { number(MPMediaItemPropertyDiscCount) }
    open var artwork: MPMediaItemArtwork? { of(MPMediaItemPropertyArtwork) }
    open var isExplicitItem: Bool { of(MPMediaItemPropertyIsExplicit) ?? false }
    open var lyrics: String? { of(MPMediaItemPropertyLyrics) }
    open var isCompilation: Bool { of(MPMediaItemPropertyIsCompilation) ?? false }
    open var releaseDate: Date? { of(MPMediaItemPropertyReleaseDate) }
    open var beatsPerMinute: Int { number(MPMediaItemPropertyBeatsPerMinute) }
    open var comments: String? { of(MPMediaItemPropertyComments) }
    open var assetURL: URL? { of(MPMediaItemPropertyAssetURL) }
    open var isCloudItem: Bool { of(MPMediaItemPropertyIsCloudItem) ?? false }
    open var hasProtectedAsset: Bool { of(MPMediaItemPropertyHasProtectedAsset) ?? false }
    open var podcastTitle: String? { of(MPMediaItemPropertyPodcastTitle) }
    open var podcastPersistentID: UInt64 { of(MPMediaItemPropertyPodcastPersistentID) ?? 0 }
    open var playCount: Int { number(MPMediaItemPropertyPlayCount) }
    open var skipCount: Int { number(MPMediaItemPropertySkipCount) }
    open var rating: Int { number(MPMediaItemPropertyRating) }
    open var lastPlayedDate: Date? { of(MPMediaItemPropertyLastPlayedDate) }
    open var userGrouping: String? { of(MPMediaItemPropertyUserGrouping) }
    open var bookmarkTime: TimeInterval { of(MPMediaItemPropertyBookmarkTime) ?? 0 }
    open var dateAdded: Date { of(MPMediaItemPropertyDateAdded) ?? Date(timeIntervalSince1970: 0) }
    open var playbackStoreID: String { of(MPMediaItemPropertyPlaybackStoreID) ?? "0" }
    open var isPreorder: Bool { of(MPMediaItemPropertyIsPreorder) ?? false }
}
open class MPMediaItemCollection: MPMediaEntity, @unchecked Sendable {
    public let items: [MPMediaItem]
    public init(items: [MPMediaItem]) { self.items = items; super.init() }
    public required init?(coder c: NSCoder) { nil }
    open var count: Int { items.count }
    open var representativeItem: MPMediaItem? { items.first }
    open var mediaTypes: MPMediaType { items.reduce([]) { $0.union($1.mediaType) } }
}
open class MPMediaPlaylist: MPMediaItemCollection, @unchecked Sendable {
    open var name: String? { nil }
    open var playlistAttributes: MPMediaPlaylistAttribute { [] }
    open var seedItems: [MPMediaItem]? { nil }
    open var descriptionText: String? { nil }
    open var authorDisplayName: String? { nil }
    open var cloudGlobalID: String? { nil }
    open func add(_ i: [MPMediaItem], completionHandler f: (((any Error)?) -> Void)? = nil) { f?(MPError(.notFound)) }
    open func addItem(withProductID i: String, completionHandler f: (((any Error)?) -> Void)? = nil) { f?(MPError(.cloudServiceCapabilityMissing)) }
}
open class MPMediaPlaylistCreationMetadata: NSObject, @unchecked Sendable { public let name: String; open var authorDisplayName: String!, descriptionText = ""; public init(name: String) { self.name = name } }
open class MPMediaPredicate: NSObject, @unchecked Sendable { override init() {} }
open class MPMediaPropertyPredicate: MPMediaPredicate, @unchecked Sendable {
    public let value: Any?, property: String, comparisonType: MPMediaPredicateComparison
    public init(value: Any?, forProperty p: String, comparisonType: MPMediaPredicateComparison = .equalTo) { (self.value, property, self.comparisonType) = (value, p, comparisonType); super.init() }
}
open class MPMediaQuerySection: NSObject, @unchecked Sendable { public let title: String, range: NSRange; init(_ t: String, _ r: NSRange) { (title, range) = (t, r) } }
open class MPMediaQuery: NSObject, @unchecked Sendable {
    open var filterPredicates: Set<MPMediaPredicate>?, groupingType = MPMediaGrouping.title
    public init(filterPredicates p: Set<MPMediaPredicate>?) { filterPredicates = p; super.init() }
    public override convenience init() { self.init(filterPredicates: nil) }
    private convenience init(_ t: MPMediaType?, _ g: MPMediaGrouping) { self.init(filterPredicates: t.map { [MPMediaPropertyPredicate(value: $0.rawValue, forProperty: MPMediaItemPropertyMediaType)] }); groupingType = g }
    open func addFilterPredicate(_ p: MPMediaPredicate) { filterPredicates = (filterPredicates ?? []).union([p]) }
    open func removeFilterPredicate(_ p: MPMediaPredicate) { filterPredicates?.remove(p) }
    /// Nothing at all to who may not look.
    private func found<T>(_ none: T) -> T? { MPMediaLibrary.authorizationStatus() == .authorized ? none : nil }
    open var items: [MPMediaItem]? { found([]) }
    open var collections: [MPMediaItemCollection]? { found([]) }
    open var itemSections: [MPMediaQuerySection]? { nil }
    open var collectionSections: [MPMediaQuerySection]? { nil }
    open class func songs() -> MPMediaQuery { MPMediaQuery([.music, .musicVideo], .title) }
    open class func albums() -> MPMediaQuery { MPMediaQuery([.music, .musicVideo], .album) }
    open class func artists() -> MPMediaQuery { MPMediaQuery([.music, .musicVideo], .artist) }
    open class func playlists() -> MPMediaQuery { MPMediaQuery(nil, .playlist) }
    open class func podcasts() -> MPMediaQuery { MPMediaQuery([.podcast, .videoPodcast], .podcastTitle) }
    open class func audiobooks() -> MPMediaQuery { MPMediaQuery(.audioBook, .album) }
    open class func compilations() -> MPMediaQuery { let q = MPMediaQuery([.music, .musicVideo], .album); q.addFilterPredicate(MPMediaPropertyPredicate(value: true, forProperty: MPMediaItemPropertyIsCompilation)); return q }
    open class func composers() -> MPMediaQuery { MPMediaQuery([.music, .musicVideo], .composer) }
    open class func genres() -> MPMediaQuery { MPMediaQuery([.music, .musicVideo], .genre) }
}
extension Notification.Name { public static let MPMediaLibraryDidChange = Self("MPMediaLibraryDidChangeNotification") }
open class MPMediaLibrary: NSObject, @unchecked Sendable {
    private static let one = MPMediaLibrary()
    public override init() { super.init() }
    open class func `default`() -> MPMediaLibrary { one }
    open var lastModifiedDate: Date { Date(timeIntervalSince1970: 0) }
    open func beginGeneratingLibraryChangeNotifications() {}
    open func endGeneratingLibraryChangeNotifications() {}
    open class func authorizationStatus() -> MPMediaLibraryAuthorizationStatus { switch _Permissions.status("media-library") { case .undetermined: .notDetermined; case .denied: .denied; case .granted: .authorized } }
    open class func requestAuthorization(_ f: @escaping @Sendable (MPMediaLibraryAuthorizationStatus) -> Void) { _Permissions.ask("media-library", "Would Like to Access Apple Music, Your Music and Video Activity, and Your Media Library", reason: "NSAppleMusicUsageDescription", otherwise: true) { yes in DispatchQueue.global().async { f(yes ? .authorized : .denied) } } }
    open class func requestAuthorization() async -> MPMediaLibraryAuthorizationStatus { await withCheckedContinuation { c in requestAuthorization { c.resume(returning: $0) } } }
    private static var refusal: MPError { MPError(authorizationStatus() == .authorized ? .cloudServiceCapabilityMissing : .permissionDenied) }
    open func addItem(withProductID i: String, completionHandler f: (([MPMediaEntity], (any Error)?) -> Void)? = nil) { f?([], Self.refusal) }
    open func getPlaylist(with u: UUID, creationMetadata m: MPMediaPlaylistCreationMetadata?, completionHandler f: @escaping (MPMediaPlaylist?, (any Error)?) -> Void) { f(nil, Self.refusal) }
}

@MainActor @objc public protocol MPMediaPickerControllerDelegate: NSObjectProtocol {
    @objc optional func mediaPicker(_ p: MPMediaPickerController, didPickMediaItems c: MPMediaItemCollection)
    @objc optional func mediaPickerDidCancel(_ p: MPMediaPickerController)
}
@MainActor open class MPMediaPickerController: UIViewController {
    public let mediaTypes: MPMediaType
    open weak var delegate: (any MPMediaPickerControllerDelegate)?
    open var allowsPickingMultipleItems = false, showsCloudItems = true, showsItemsWithProtectedAssets = true, prompt: String?
    public init(mediaTypes t: MPMediaType) { mediaTypes = t; super.init(nibName: nil, bundle: nil) }
    public convenience init() { self.init(mediaTypes: .any) }
    public required init?(coder c: NSCoder) { mediaTypes = .any; super.init(coder: c) }
    open override func viewDidLoad() { super.viewDidLoad(); unready("the sheet to choose songs in") }
}
