@_exported import Combine
@_exported import CoreGraphics
@_exported import Foundation
@_exported import SwiftUI

// Apple Music. There is no account and no catalogue here: once somebody has allowed it the library is empty, the catalogue can't be asked, and a player has nothing to play. Songs and albums can be read from JSON, as an app does in its previews and tests.

public struct MusicAuthorization: Sendable {
    public enum Status: String, Hashable, Sendable, CaseIterable, CustomStringConvertible { case notDetermined, denied, restricted, authorized; public var description: String { rawValue } }
    public static var currentStatus: Status { switch _Permissions.status("media-library") { case .undetermined: .notDetermined; case .denied: .denied; case .granted: .authorized } }
    @discardableResult public static func request() async -> Status {
        await withCheckedContinuation { c in _Permissions.ask("media-library", "Would Like to Access Apple Music, Your Music and Video Activity, and Your Media Library", reason: "NSAppleMusicUsageDescription", otherwise: true) { _ in c.resume() } }
        return currentStatus
    }
}
public enum MusicTokenRequestError: Error, Sendable, CustomStringConvertible { case unknown, permissionDenied, privacyAcknowledgementRequired, developerTokenRequestFailed, userTokenRequestFailed, userTokenRevoked, userNotSignedIn; public var description: String { "\(Mirror(reflecting: self).children.first?.label ?? "developerTokenRequestFailed")" } }
public struct MusicSubscription: Equatable, Hashable, Sendable {
    public enum Error: String, Swift.Error, Sendable { case unknown, permissionDenied, privacyAcknowledgementRequired }
    public let canPlayCatalogContent: Bool, canBecomeSubscriber: Bool, hasCloudLibraryEnabled: Bool
    public static var current: MusicSubscription { get async throws { if MusicAuthorization.currentStatus != .authorized { throw Error.permissionDenied }; throw Error.unknown } }
    public static var subscriptionUpdates: AsyncStream<MusicSubscription> { AsyncStream { _ in } }
}

// MARK: Things of music

public struct MusicItemID: RawRepresentable, Hashable, Codable, Sendable, ExpressibleByStringLiteral, CustomStringConvertible { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ s: String) { rawValue = s }; public init(stringLiteral s: String) { rawValue = s }; public init(from d: any Decoder) throws { rawValue = try d.singleValueContainer().decode(String.self) }; public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(rawValue) }; public var description: String { rawValue } }
public protocol MusicItem: Equatable, Hashable, Identifiable, Sendable where ID == MusicItemID { var id: MusicItemID { get } }
public protocol PlayableMusicItem: MusicItem {}
public protocol MusicCatalogSearchable: MusicItem {}
public protocol MusicLibraryRequestable: MusicItem {}
public struct Artwork: Hashable, Codable, Sendable {
    private let address: String?
    public let maximumWidth: Int, maximumHeight: Int, alternateText: String? = nil
    public var backgroundColor: CGColor? { nil }
    public var primaryTextColor: CGColor? { nil }
    public var secondaryTextColor: CGColor? { nil }
    private enum CodingKeys: String, CodingKey { case address = "url", maximumWidth = "width", maximumHeight = "height" }
    public func url(width w: Int, height h: Int) -> URL? { address.flatMap { URL(string: $0.replacingOccurrences(of: "{w}", with: "\(w)").replacingOccurrences(of: "{h}", with: "\(h)")) } }
}
public struct ArtworkImage: View {
    let artwork: Artwork, width: CGFloat?, height: CGFloat?
    public init(_ a: Artwork, width w: CGFloat) { (artwork, width, height) = (a, w, w) }
    public init(_ a: Artwork, height h: CGFloat) { (artwork, width, height) = (a, h, h) }
    public init(_ a: Artwork, width w: CGFloat, height h: CGFloat) { (artwork, width, height) = (a, w, h) }
    public var body: some View { AsyncImage(url: artwork.url(width: Int(width ?? 0), height: Int(height ?? 0))) { $0.resizable() } placeholder: { Color.gray.opacity(0.3) }.frame(width: width, height: height) }
}
public enum ContentRating: String, Codable, Hashable, Sendable { case clean, explicit }
public struct PlayParameters: Hashable, Codable, Sendable { let id: String? }
public struct PreviewAsset: Hashable, Codable, Sendable { public let url: URL?; public var artwork: Artwork? { nil } }
public struct EditorialNotes: Hashable, Codable, Sendable { public let short: String?, standard: String?; public var name: String? { nil }; public var tagline: String? { nil } }
/// What Apple's service sends: a name and its words below `attributes`
private struct Sent<A: Codable>: Codable { let id: MusicItemID, attributes: A }
private func day(_ s: String?) -> Date? { guard let s else { return nil }; let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyyy-MM-dd"; return f.date(from: s) }
public struct Song: PlayableMusicItem, MusicCatalogSearchable, MusicLibraryRequestable, Codable {
    struct Words: Codable, Hashable, Sendable { var name: String, artistName: String, albumName: String?, artwork: Artwork?, durationInMillis: Int?, genreNames: [String]?, trackNumber: Int?, discNumber: Int?, releaseDate: String?, isrc: String?, contentRating: ContentRating?, url: URL?, composerName: String?, hasLyrics: Bool?, playParams: PlayParameters?, previews: [PreviewAsset]? }
    public let id: MusicItemID; let w: Words
    public init(from d: any Decoder) throws { let s = try Sent<Words>(from: d); (id, w) = (s.id, s.attributes) }
    public func encode(to e: any Encoder) throws { try Sent(id: id, attributes: w).encode(to: e) }
    public var title: String { w.name }
    public var artistName: String { w.artistName }
    public var albumTitle: String? { w.albumName }
    public var artwork: Artwork? { w.artwork }
    public var duration: TimeInterval? { w.durationInMillis.map { Double($0) / 1000 } }
    public var genreNames: [String] { w.genreNames ?? [] }
    public var trackNumber: Int? { w.trackNumber }
    public var discNumber: Int? { w.discNumber }
    public var releaseDate: Date? { day(w.releaseDate) }
    public var isrc: String? { w.isrc }
    public var contentRating: ContentRating? { w.contentRating }
    public var url: URL? { w.url }
    public var composerName: String? { w.composerName }
    public var hasLyrics: Bool { w.hasLyrics ?? false }
    public var playParameters: PlayParameters? { w.playParams }
    public var previewAssets: [PreviewAsset]? { w.previews }
    public var albums: MusicItemCollection<Album>? { nil }
    public var artists: MusicItemCollection<Artist>? { nil }
}
public struct Album: PlayableMusicItem, MusicCatalogSearchable, MusicLibraryRequestable, Codable {
    struct Words: Codable, Hashable, Sendable { var name: String, artistName: String, artwork: Artwork?, genreNames: [String]?, releaseDate: String?, trackCount: Int?, recordLabel: String?, copyright: String?, upc: String?, isSingle: Bool?, isCompilation: Bool?, isComplete: Bool?, contentRating: ContentRating?, url: URL?, playParams: PlayParameters?, editorialNotes: EditorialNotes? }
    public let id: MusicItemID; let w: Words
    public init(from d: any Decoder) throws { let s = try Sent<Words>(from: d); (id, w) = (s.id, s.attributes) }
    public func encode(to e: any Encoder) throws { try Sent(id: id, attributes: w).encode(to: e) }
    public var title: String { w.name }
    public var artistName: String { w.artistName }
    public var artwork: Artwork? { w.artwork }
    public var genreNames: [String] { w.genreNames ?? [] }
    public var releaseDate: Date? { day(w.releaseDate) }
    public var trackCount: Int { w.trackCount ?? 0 }
    public var recordLabelName: String? { w.recordLabel }
    public var copyright: String? { w.copyright }
    public var upc: String? { w.upc }
    public var isSingle: Bool? { w.isSingle }
    public var isCompilation: Bool? { w.isCompilation }
    public var isComplete: Bool? { w.isComplete }
    public var contentRating: ContentRating? { w.contentRating }
    public var url: URL? { w.url }
    public var playParameters: PlayParameters? { w.playParams }
    public var editorialNotes: EditorialNotes? { w.editorialNotes }
    public var tracks: MusicItemCollection<Track>? { nil }
    public var artists: MusicItemCollection<Artist>? { nil }
    public func with(_ p: [PartialMusicAsyncProperty<Album>]) async throws -> Album { throw MusicTokenRequestError.developerTokenRequestFailed }
}
public struct Artist: MusicCatalogSearchable, MusicLibraryRequestable, Codable {
    struct Words: Codable, Hashable, Sendable { var name: String, artwork: Artwork?, genreNames: [String]?, url: URL?, editorialNotes: EditorialNotes? }
    public let id: MusicItemID; let w: Words
    public init(from d: any Decoder) throws { let s = try Sent<Words>(from: d); (id, w) = (s.id, s.attributes) }
    public func encode(to e: any Encoder) throws { try Sent(id: id, attributes: w).encode(to: e) }
    public var name: String { w.name }
    public var artwork: Artwork? { w.artwork }
    public var genreNames: [String]? { w.genreNames }
    public var url: URL? { w.url }
    public var editorialNotes: EditorialNotes? { w.editorialNotes }
    public var albums: MusicItemCollection<Album>? { nil }
    public var topSongs: MusicItemCollection<Song>? { nil }
    public func with(_ p: [PartialMusicAsyncProperty<Artist>]) async throws -> Artist { throw MusicTokenRequestError.developerTokenRequestFailed }
}
public struct Playlist: PlayableMusicItem, MusicCatalogSearchable, MusicLibraryRequestable, Codable {
    struct Words: Codable, Hashable, Sendable { var name: String, curatorName: String?, artwork: Artwork?, url: URL?, lastModifiedDate: String?, playParams: PlayParameters?, description: EditorialNotes? }
    public let id: MusicItemID; let w: Words
    public init(from d: any Decoder) throws { let s = try Sent<Words>(from: d); (id, w) = (s.id, s.attributes) }
    public func encode(to e: any Encoder) throws { try Sent(id: id, attributes: w).encode(to: e) }
    public var name: String { w.name }
    public var curatorName: String? { w.curatorName }
    public var artwork: Artwork? { w.artwork }
    public var url: URL? { w.url }
    public var lastModifiedDate: Date? { w.lastModifiedDate.flatMap { ISO8601DateFormatter().date(from: $0) } }
    public var playParameters: PlayParameters? { w.playParams }
    public var standardDescription: String? { w.description?.standard }
    public var shortDescription: String? { w.description?.short }
    public var tracks: MusicItemCollection<Track>? { nil }
    public func with(_ p: [PartialMusicAsyncProperty<Playlist>]) async throws -> Playlist { throw MusicTokenRequestError.developerTokenRequestFailed }
}
public struct Genre: MusicLibraryRequestable, Codable { struct Words: Codable, Hashable, Sendable { var name: String }; public let id: MusicItemID; let w: Words; public init(from d: any Decoder) throws { let s = try Sent<Words>(from: d); (id, w) = (s.id, s.attributes) }; public func encode(to e: any Encoder) throws { try Sent(id: id, attributes: w).encode(to: e) }; public var name: String { w.name }; public var parent: Genre? { nil } }
public struct Station: PlayableMusicItem, MusicCatalogSearchable, Codable { struct Words: Codable, Hashable, Sendable { var name: String, artwork: Artwork?, url: URL?, isLive: Bool? }; public let id: MusicItemID; let w: Words; public init(from d: any Decoder) throws { let s = try Sent<Words>(from: d); (id, w) = (s.id, s.attributes) }; public func encode(to e: any Encoder) throws { try Sent(id: id, attributes: w).encode(to: e) }; public var name: String { w.name }; public var artwork: Artwork? { w.artwork }; public var url: URL? { w.url }; public var isLive: Bool { w.isLive ?? false } }
public enum Track: PlayableMusicItem, MusicLibraryRequestable, Codable {
    case song(Song)
    public init(from d: any Decoder) throws { self = .song(try Song(from: d)) }
    public func encode(to e: any Encoder) throws { try song.encode(to: e) }
    private var song: Song { switch self { case .song(let s): s } }
    public var id: MusicItemID { song.id }
    public var title: String { song.title }
    public var artistName: String { song.artistName }
    public var albumTitle: String? { song.albumTitle }
    public var artwork: Artwork? { song.artwork }
    public var duration: TimeInterval? { song.duration }
    public var trackNumber: Int? { song.trackNumber }
    public var playParameters: PlayParameters? { song.playParameters }
}
public struct PartialMusicAsyncProperty<Root>: Sendable {}
extension PartialMusicAsyncProperty<Album> { public static var tracks: Self { Self() }; public static var artists: Self { Self() } }
extension PartialMusicAsyncProperty<Artist> { public static var albums: Self { Self() }; public static var topSongs: Self { Self() } }
extension PartialMusicAsyncProperty<Playlist> { public static var tracks: Self { Self() } }
public struct MusicItemCollection<Item: MusicItem>: RandomAccessCollection, ExpressibleByArrayLiteral, Equatable, Hashable, Sendable {
    private var all: [Item]
    public let title: String? = nil, hasNextBatch = false
    public init<S: Sequence>(_ s: S, title: String? = nil) where S.Element == Item { all = Array(s) }
    public init(arrayLiteral e: Item...) { all = e }
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Item { all[i] }
    public func nextBatch(limit: Int? = nil) async throws -> Self? { nil }
    public static func + (a: Self, b: Self) -> Self { Self(a.all + b.all) }
    public static func += (a: inout Self, b: Self) { a.all += b.all }
}
extension MusicItemCollection: Decodable where Item: Decodable { private enum CodingKeys: CodingKey { case data }; public init(from d: any Decoder) throws { all = try d.container(keyedBy: CodingKeys.self).decode([Item].self, forKey: .data) } }
extension MusicItemCollection: Encodable where Item: Encodable { public func encode(to e: any Encoder) throws { var c = e.container(keyedBy: CodingKeys.self); try c.encode(all, forKey: .data) } }

// MARK: Asking the catalogue

public struct MusicCatalogSearchRequest: Equatable, Hashable, Sendable {
    public static func == (a: Self, b: Self) -> Bool { a.term == b.term && a.limit == b.limit }
    public func hash(into h: inout Hasher) { h.combine(term) }
    public let term: String, types: [any MusicCatalogSearchable.Type]
    public var limit: Int?, offset: Int?, includeTopResults = false
    public init(term t: String, types k: [any MusicCatalogSearchable.Type]) { (term, types) = (t, k) }
    public func response() async throws -> MusicCatalogSearchResponse { throw MusicTokenRequestError.developerTokenRequestFailed }
}
public struct MusicCatalogSearchResponse: Equatable, Hashable, Sendable { public let songs: MusicItemCollection<Song>, albums: MusicItemCollection<Album>, artists: MusicItemCollection<Artist>, playlists: MusicItemCollection<Playlist>, stations: MusicItemCollection<Station> }
public struct MusicCatalogResourceRequest<Item: MusicItem>: Sendable {
    public var limit: Int?, properties: [PartialMusicAsyncProperty<Item>] = []
    public init() {}
    public init<V>(matching k: KeyPath<Item, V>, equalTo v: V) {}
    public init<V>(matching k: KeyPath<Item, V>, memberOf v: [V]) {}
    public func response() async throws -> MusicCatalogResourceResponse<Item> { throw MusicTokenRequestError.developerTokenRequestFailed }
}
public struct MusicCatalogResourceResponse<Item: MusicItem>: Sendable { public let items: MusicItemCollection<Item> }
public struct MusicDataRequest: Sendable {
    public var urlRequest: URLRequest
    public init(urlRequest r: URLRequest) { urlRequest = r }
    public static var currentCountryCode: String { get async throws { throw MusicTokenRequestError.developerTokenRequestFailed } }
    public func response() async throws -> MusicDataResponse { throw MusicTokenRequestError.developerTokenRequestFailed }
}
public struct MusicDataResponse: Sendable { public let data: Data, urlResponse: HTTPURLResponse }
public struct MusicLibraryRequest<Item: MusicLibraryRequestable>: Sendable {
    public var limit: Int?, offset: Int?, includeOnlyDownloadedContent = false
    public init() {}
    public mutating func filter<V>(matching k: KeyPath<Item, V>, equalTo v: V) {}
    public mutating func filter(text: String) {}
    public mutating func sort<V>(by k: KeyPath<Item, V>, ascending: Bool) {}
    public func response() async throws -> MusicLibraryResponse<Item> { guard MusicAuthorization.currentStatus == .authorized else { throw MusicTokenRequestError.permissionDenied }; return MusicLibraryResponse(items: []) }
}
public struct MusicLibraryResponse<Item: MusicLibraryRequestable>: Sendable { public let items: MusicItemCollection<Item> }
public final class MusicLibrary: Sendable { public static let shared = MusicLibrary(); public enum Error: String, Swift.Error, Sendable { case unknown, permissionDenied, itemAlreadyAdded, unableToAddItem }; public func add<I: MusicItem>(_ i: I) async throws { throw Error.unableToAddItem } }

// MARK: Players

open class MusicPlayer: @unchecked Sendable {
    public enum PlaybackStatus: String, Hashable, Sendable { case stopped, playing, paused, interrupted, seekingForward, seekingBackward }
    public enum RepeatMode: Hashable, Sendable { case none, one, all }
    public enum ShuffleMode: Hashable, Sendable { case off, songs }
    public class State: ObservableObject, @unchecked Sendable { @Published public internal(set) var playbackStatus = PlaybackStatus.stopped; @Published public var playbackRate: Float = 0; @Published public var repeatMode: RepeatMode?; @Published public var shuffleMode: ShuffleMode?; public let isPreparedToPlay = false }
    public class Queue: ObservableObject, ExpressibleByArrayLiteral, @unchecked Sendable {
        public struct Entry: Identifiable, Equatable, Sendable { public let id: String, title: String, subtitle: String?, artwork: Artwork?, isTransient = false; public init<I: PlayableMusicItem>(_ i: I) { id = i.id.rawValue; let s = i as? Song ?? { if case .song(let s)? = i as? Track { s } else { nil } }(); (title, subtitle, artwork) = (s?.title ?? "", s?.artistName, s?.artwork) } }
        public struct Entries: RandomAccessCollection, Sendable { var all: [Entry]; public var startIndex: Int { 0 }; public var endIndex: Int { all.count }; public subscript(i: Int) -> Entry { all[i] } }
        @Published public var entries: Entries
        @Published public var currentEntry: Entry?
        public init<S: Sequence>(for s: S, startingAt i: S.Element? = nil) where S.Element: PlayableMusicItem { let e = s.map(Entry.init); entries = Entries(all: e); currentEntry = i.flatMap { o in e.first { $0.id == o.id.rawValue } } ?? e.first }
        public init(album a: Album, startingAt: Track) { entries = Entries(all: []) }
        public required init(arrayLiteral e: any PlayableMusicItem...) { func entry<I: PlayableMusicItem>(_ i: I) -> Entry { Entry(i) }; let all = e.map { entry($0) }; entries = Entries(all: all); currentEntry = all.first }
    }
    public let state = State()
    init() {}
    public var playbackTime: TimeInterval = 0
    public var isPreparedToPlay: Bool { false }
    public func prepareToPlay() async throws { throw MusicTokenRequestError.developerTokenRequestFailed }
    public func play() async throws { throw MusicTokenRequestError.developerTokenRequestFailed }
    public func pause() {}
    public func stop() {}
    public func beginSeekingForward() {}
    public func beginSeekingBackward() {}
    public func endSeeking() {}
    public func skipToNextEntry() async throws { throw MusicTokenRequestError.developerTokenRequestFailed }
    public func skipToPreviousEntry() async throws { throw MusicTokenRequestError.developerTokenRequestFailed }
    public func restartCurrentEntry() {}
}
public final class ApplicationMusicPlayer: MusicPlayer, @unchecked Sendable { public static let shared = ApplicationMusicPlayer(); public var queue: Queue = [] }
public final class SystemMusicPlayer: MusicPlayer, @unchecked Sendable { public static let shared = SystemMusicPlayer(); public var queue: Queue = [] }

// MARK: The offer of a subscription

public struct MusicSubscriptionOffer: Sendable {
    public struct Options: Sendable { public enum Action: Sendable { case subscribe }; public enum MessageIdentifier: Sendable { case join, connect, addMusic, playMusic }; public var messageIdentifier: MessageIdentifier?, itemID: MusicItemID?, affiliateToken: String?, campaignToken: String?; public static let `default` = Self(); public init(messageIdentifier m: MessageIdentifier? = nil, itemID i: MusicItemID? = nil, affiliateToken a: String? = nil, campaignToken c: String? = nil) { (messageIdentifier, itemID, affiliateToken, campaignToken) = (m, i, a, c) } }
}
private struct Offer: ViewModifier { @Binding var isShown: Bool; func body(content: Content) -> some View { content.onChange(of: isShown, initial: true) { if isShown { unready("the offer of Apple Music, which needs an account") } } } }
extension View { public func musicSubscriptionOffer(isPresented: Binding<Bool>, options: MusicSubscriptionOffer.Options = .default, onLoadCompletion: @escaping ((any Error)?) -> Void = { _ in }) -> some View { modifier(Offer(isShown: isPresented)) } }
