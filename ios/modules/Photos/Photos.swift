@_exported import AVFoundation
@_exported import CoreLocation
import ImageIO
@_exported import UIKit
@_exported import UniformTypeIdentifiers

// The pictures of this phone: the files in the folder `Photos` of the app's home, the same ones that a picker shows. An app may put more
// there, take some away and make albums; what a file doesn't say of itself, such as whether it's a favourite, is kept beside it.

public let PHPhotosErrorDomain = "PHPhotosErrorDomain"
public struct PHPhotosError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("PHPhotosErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = PHPhotosError; case internalError = -1, userCancelled = 3072, libraryVolumeOffline = 3114, relinquishingLibraryBundleToWriter = 3142, switchingSystemPhotoLibrary = 3143, networkAccessRequired = 3164, networkError = 3169, identifierNotFound = 3201, multipleIdentifiersFound = 3202, persistentChangeTokenExpired = 3105, persistentChangeDetailsUnavailable = 3210, changeNotSupported = 3300, operationInterrupted = 3301, invalidResource = 3302, missingResource = 3303, notEnoughSpace = 3305, requestNotSupportedForAsset = 3306, accessRestricted = 3310, accessUserDenied = 3311, limitExceeded = 3307, libraryInFileProviderSyncRoot = 5423 }
    public static var errorDomain: String { PHPhotosErrorDomain }
    public static let internalError = Code.internalError, userCancelled = Code.userCancelled, libraryVolumeOffline = Code.libraryVolumeOffline, relinquishingLibraryBundleToWriter = Code.relinquishingLibraryBundleToWriter, switchingSystemPhotoLibrary = Code.switchingSystemPhotoLibrary, networkAccessRequired = Code.networkAccessRequired, networkError = Code.networkError, identifierNotFound = Code.identifierNotFound, multipleIdentifiersFound = Code.multipleIdentifiersFound, persistentChangeTokenExpired = Code.persistentChangeTokenExpired, persistentChangeDetailsUnavailable = Code.persistentChangeDetailsUnavailable, changeNotSupported = Code.changeNotSupported, operationInterrupted = Code.operationInterrupted, invalidResource = Code.invalidResource, missingResource = Code.missingResource, notEnoughSpace = Code.notEnoughSpace, requestNotSupportedForAsset = Code.requestNotSupportedForAsset, accessRestricted = Code.accessRestricted, accessUserDenied = Code.accessUserDenied, limitExceeded = Code.limitExceeded, libraryInFileProviderSyncRoot = Code.libraryInFileProviderSyncRoot
}
@_foreign("PHAuthorizationStatus") public enum PHAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized, limited }
@_foreign("PHAccessLevel") public enum PHAccessLevel: Int, Sendable { case addOnly = 1, readWrite }
@_foreign("PHAssetMediaType") public enum PHAssetMediaType: Int, Sendable { case unknown, image, video, audio }
@_foreign("PHAssetMediaSubtype") public struct PHAssetMediaSubtype: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let photoPanorama = Self(rawValue: 1), photoHDR = Self(rawValue: 2), photoScreenshot = Self(rawValue: 4), photoLive = Self(rawValue: 8), photoDepthEffect = Self(rawValue: 16), photoAnimation = Self(rawValue: 64), spatialMedia = Self(rawValue: 1024), videoStreamed = Self(rawValue: 65536), videoHighFrameRate = Self(rawValue: 131072), videoTimelapse = Self(rawValue: 262144), videoScreenRecording = Self(rawValue: 524288), videoCinematic = Self(rawValue: 2097152) }
@_foreign("PHAssetSourceType") public struct PHAssetSourceType: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let typeUserLibrary = Self(rawValue: 1), typeCloudShared = Self(rawValue: 2), typeiTunesSynced = Self(rawValue: 4) }
@_foreign("PHAssetEditOperation") public enum PHAssetEditOperation: Int, Sendable { case delete = 1, content, properties }
@_foreign("PHAssetCollectionType") public enum PHAssetCollectionType: Int, Sendable { case album = 1, smartAlbum, moment }
@_foreign("PHAssetCollectionSubtype") public enum PHAssetCollectionSubtype: Int, Sendable {
    case albumRegular = 2, albumSyncedEvent, albumSyncedFaces, albumSyncedAlbum, albumImported, albumMyPhotoStream = 100, albumCloudShared
    case smartAlbumGeneric = 200, smartAlbumPanoramas, smartAlbumVideos, smartAlbumFavorites, smartAlbumTimelapses, smartAlbumAllHidden, smartAlbumRecentlyAdded, smartAlbumBursts, smartAlbumSlomoVideos, smartAlbumUserLibrary, smartAlbumSelfPortraits, smartAlbumScreenshots, smartAlbumDepthEffect, smartAlbumLivePhotos, smartAlbumAnimated, smartAlbumLongExposures, smartAlbumUnableToUpload, smartAlbumRAW, smartAlbumCinematic, smartAlbumSpatial, smartAlbumScreenRecordings
    case any = 9223372036854775807
}
@_foreign("PHAssetResourceType") public enum PHAssetResourceType: Int, Sendable { case photo = 1, video, audio, alternatePhoto, fullSizePhoto, fullSizeVideo, adjustmentData, adjustmentBasePhoto, pairedVideo, fullSizePairedVideo, adjustmentBasePairedVideo, adjustmentBaseVideo, photoProxy = 19 }

// MARK: What there is

/// What is known of each file by its name, and the albums
struct Notes: Codable {
    struct One: Codable, Equatable { var favorite = false, hidden = false, made: Date?, place: [Double]?, stars: Int?, caption: String?, words: [String]?, edit: Edit?; var isPlain: Bool { self == One() } }
    /// What an app said of its edit. The file as it was before lies in the folder `originals`.
    struct Edit: Codable, Equatable { let format: String, version: String, data: Data, at: Date }
    struct Album: Codable { let id: String; var title: String, names: [String] }
    var ones: [String: One] = [:], albums: [Album] = []
    /// Libraries from before there were any have none.
    var folders: [Folder]?
}
final class Roll: @unchecked Sendable {
    static let shared = Roll()
    private let lock = NSRecursiveLock()
    static let folder = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Photos", isDirectory: true), file = URL(fileURLWithPath: NSHomeDirectory() + "/Library/.photos"), originals = URL(fileURLWithPath: NSHomeDirectory() + "/Library/.photos-originals", isDirectory: true)
    private var own: Notes = (try? JSONDecoder().decode(Notes.self, from: Data(contentsOf: file))) ?? Notes()
    var notes: Notes { get { lock.withLock { own } } set { lock.withLock { own = newValue; try? JSONEncoder().encode(newValue).write(to: Self.file) } } }
    /// How large each is, read once. Another may come to have the name of one that is gone.
    private var sizes: [String: (Int, Int)] = [:]
    func size(_ u: URL, _ isFilm: Bool) -> (Int, Int) {
        let v = try? URL(fileURLWithPath: u.path).resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey]), key = "\(u.lastPathComponent) \(v?.contentModificationDate?.timeIntervalSinceReferenceDate ?? 0) \(v?.fileSize ?? 0)"
        if let s = lock.withLock({ sizes[key] }) { return s }
        var s = (0, 0)
        if isFilm { if let t = AVURLAsset(url: u).tracks(withMediaType: .video).first { let b = CGRect(origin: .zero, size: t.naturalSize).applying(t.preferredTransform); s = (Int(b.width), Int(b.height)) } }
        else if let i = CGImageSourceCreateWithURL(u as CFURL, nil), let p = CGImageSourceCopyPropertiesAtIndex(i, 0, nil) as? [CFString: Any], let w = p[kCGImagePropertyPixelWidth] as? Int, let h = p[kCGImagePropertyPixelHeight] as? Int { s = (p[kCGImagePropertyOrientation] as? Int ?? 1) > 4 ? (h, w) : (w, h) }
        lock.withLock { sizes[key] = s }
        return s
    }
    /// All, the oldest first
    func all() -> [PHAsset] {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey], notes = notes
        return ((try? FileManager.default.contentsOfDirectory(at: Self.folder, includingPropertiesForKeys: Array(keys))) ?? []).compactMap { u in
            guard let t = UTType(filenameExtension: u.pathExtension), t.conforms(to: .image) || t.conforms(to: .movie) else { return nil }
            return PHAsset(u, t, (try? u.resourceValues(forKeys: keys))?.contentModificationDate, notes.ones[u.lastPathComponent] ?? .init())
        }.sorted { ($0.creationDate ?? .distantPast, $0.name) < ($1.creationDate ?? .distantPast, $1.name) }
    }
}

open class PHObject: NSObject, NSCopying, @unchecked Sendable {
    public let localIdentifier: String
    init(_ i: String) { localIdentifier = i }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? PHObject)?.localIdentifier == localIdentifier }
    open override var hash: Int { localIdentifier.hashValue }
    /// The same one with something else said of it
    fileprivate func isOther(_ now: PHObject) -> Bool {
        switch (self, now) {
        case let (a, b) as (PHAsset, PHAsset): a.note != b.note || a.modified != b.modified
        case let (a, b) as (PHCollection, PHCollection): a.localizedTitle != b.localizedTitle
        default: false
        }
    }
}
open class PHObjectPlaceholder: PHObject, @unchecked Sendable {}
open class PHAsset: PHObject, @unchecked Sendable {
    let url: URL, type: UTType, note: Notes.One, modified: Date?
    var name: String { url.lastPathComponent }
    /// As long as Apple's and always the same for one file
    static func identifier(_ name: String) -> String {
        var (a, b) = (UInt64(0xcbf29ce484222325), UInt64(0x84222325cbf29ce4))
        for c in name.utf8 { a = (a ^ UInt64(c)) &* 0x100000001b3; b = (b &+ UInt64(c)) &* 0x9e3779b97f4a7c15; b ^= b >> 29 }
        func hex(_ v: UInt64) -> String { let s = String(v, radix: 16, uppercase: true); return String(repeating: "0", count: 16 - s.count) + s }
        let h = Array(hex(a) + hex(b))
        return [h[0..<8], h[8..<12], h[12..<16], h[16..<20], h[20..<32]].map { String($0) }.joined(separator: "-") + "/L0/001"
    }
    /// For PhotosUI
    public static func _identifier(of u: URL) -> String { identifier(u.lastPathComponent) }
    init(_ u: URL, _ t: UTType, _ m: Date?, _ n: Notes.One) { (url, type, modified, note) = (u, t, m, n); super.init(Self.identifier(u.lastPathComponent)) }
    /// The file as it was before any edit
    var original: URL { note.edit == nil ? url : Roll.originals.appendingPathComponent(name) }
    open var mediaType: PHAssetMediaType { type.conforms(to: .movie) ? .video : .image }
    open var mediaSubtypes: PHAssetMediaSubtype { [] }
    open var playbackStyle: PlaybackStyle { mediaType == .video ? .video : type.conforms(to: .gif) ? .imageAnimated : .image }
    open var pixelWidth: Int { Roll.shared.size(url, mediaType == .video).0 }
    open var pixelHeight: Int { Roll.shared.size(url, mediaType == .video).1 }
    open var creationDate: Date? { note.made ?? modified }
    open var modificationDate: Date? { modified }
    open var addedDate: Date? { modified }
    open var location: CLLocation? { note.place.map { CLLocation(latitude: $0[0], longitude: $0[1]) } }
    open var duration: TimeInterval { mediaType == .video ? AVURLAsset(url: url).duration.seconds : 0 }
    open var isFavorite: Bool { note.favorite }
    open var isHidden: Bool { note.hidden }
    open var isSyncFailureHidden: Bool { false }
    open var hasAdjustments: Bool { note.edit != nil }
    open var adjustmentFormatIdentifier: String? { note.edit?.format }
    open var sourceType: PHAssetSourceType { .typeUserLibrary }
    open var burstIdentifier: String? { nil }
    open var representsBurst: Bool { false }
    open func canPerform(_ o: PHAssetEditOperation) -> Bool { PHPhotoLibrary.sees }
    /// By the names that a predicate has for them
    open override func value(forKey k: String) -> Any? {
        switch k { case "mediaType": mediaType.rawValue; case "mediaSubtypes", "mediaSubtype": Int(mediaSubtypes.rawValue); case "creationDate": creationDate; case "modificationDate": modificationDate; case "pixelWidth": pixelWidth; case "pixelHeight": pixelHeight; case "duration": duration; case "isFavorite", "favorite": isFavorite; case "isHidden", "hidden": isHidden; case "localIdentifier": localIdentifier; default: super.value(forKey: k) }
    }

    static func found(_ o: PHFetchOptions?, _ which: @escaping (PHAsset) -> Bool = { _ in true }) -> PHFetchResult<PHAsset> {
        PHPhotoLibrary.ask()
        guard PHPhotoLibrary.sees else { return PHFetchResult([]) }
        return PHFetchResult(o) { o in kept(Roll.shared.all(), o).filter(which).first(o?.fetchLimit ?? 0) }
    }
    fileprivate static func kept(_ all: [PHAsset], _ o: PHFetchOptions?) -> [PHAsset] {
        var all = all.filter { (o?.includeHiddenAssets == true || !$0.isHidden) && (o?.predicate?.evaluate(with: $0) ?? true) }
        if let s = o?.sortDescriptors, !s.isEmpty { all = (all as NSArray).sortedArray(using: s) as! [PHAsset] }
        return all
    }
    open class func fetchAssets(with o: PHFetchOptions?) -> PHFetchResult<PHAsset> { found(o) }
    open class func fetchAssets(with t: PHAssetMediaType, options o: PHFetchOptions?) -> PHFetchResult<PHAsset> { found(o) { $0.mediaType == t } }
    open class func fetchAssets(withLocalIdentifiers i: [String], options o: PHFetchOptions?) -> PHFetchResult<PHAsset> { found(o) { i.contains($0.localIdentifier) } }
    open class func fetchAssets(in c: PHAssetCollection, options o: PHFetchOptions?) -> PHFetchResult<PHAsset> { PHPhotoLibrary.sees ? PHFetchResult(o) { o in kept(c.all(), o).first(o?.fetchLimit ?? 0) } : PHFetchResult([]) }
    open class func fetchKeyAssets(in c: PHAssetCollection, options o: PHFetchOptions?) -> PHFetchResult<PHAsset>? { let all = fetchAssets(in: c, options: o); return PHFetchResult(Array(all.items.suffix(3))) }
}
extension Array { fileprivate func first(_ most: Int) -> [Element] { most > 0 ? Array(prefix(most)) : self } }

open class PHFetchOptions: NSObject, NSCopying, @unchecked Sendable {
    /// A hint. What an asset's file says is read when it is asked for.
    open var prefetchAssetExtendedMetadata = false
    open var predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor]?, includeHiddenAssets = false, includeAllBurstAssets = false, includeAssetSourceTypes: PHAssetSourceType = [], fetchLimit = 0, wantsIncrementalChangeDetails = true
    public override init() { super.init() }
    public func copy(with: NSZone? = nil) -> Any { let o = PHFetchOptions(); (o.predicate, o.sortDescriptors, o.includeHiddenAssets, o.fetchLimit, o.wantsIncrementalChangeDetails) = (predicate, sortDescriptors, includeHiddenAssets, fetchLimit, wantsIncrementalChangeDetails); return o }
}
open class PHFetchResult<ObjectType: AnyObject>: NSObject, NSCopying, NSFastEnumeration, @unchecked Sendable {
    let items: [ObjectType]
    /// How it was asked for, to ask again once something is different
    private let again: (() -> [ObjectType])?
    let tellsSteps: Bool
    init(_ i: [ObjectType]) { (items, again, tellsSteps) = (i, nil, true) }
    init(_ o: PHFetchOptions?, _ f: @escaping (PHFetchOptions?) -> [ObjectType]) {
        let o = o?.copy() as? PHFetchOptions
        (items, again, tellsSteps) = (f(o), { f(o) }, o?.wantsIncrementalChangeDetails != false)
    }
    private init(_ i: [ObjectType], _ f: @escaping () -> [ObjectType], _ steps: Bool) { (items, again, tellsSteps) = (i, f, steps) }
    func now() -> PHFetchResult { again.map { PHFetchResult($0(), $0, tellsSteps) } ?? self }
    public override convenience init() { self.init([]) }
    public func copy(with: NSZone? = nil) -> Any { self }
    open var count: Int { items.count }
    open var firstObject: ObjectType? { items.first }
    open var lastObject: ObjectType? { items.last }
    open func object(at i: Int) -> ObjectType { items[i] }
    open subscript(_ i: Int) -> ObjectType { items[i] }
    open func contains(_ o: ObjectType) -> Bool { index(of: o) != NSNotFound }
    open func index(of o: ObjectType) -> Int { items.firstIndex { ($0 as? NSObject)?.isEqual(o) ?? ($0 === o) } ?? NSNotFound }
    open func index(of o: ObjectType, in r: NSRange) -> Int { let i = index(of: o); return r.contains(i) ? i : NSNotFound }
    open func objects(at s: IndexSet) -> [ObjectType] { s.map { items[$0] } }
    open func enumerateObjects(_ f: @escaping (ObjectType, Int, UnsafeMutablePointer<ObjCBool>) -> Void) { walk(Array(items.indices), f) }
    open func enumerateObjects(options o: NSEnumerationOptions = [], using f: @escaping (ObjectType, Int, UnsafeMutablePointer<ObjCBool>) -> Void) { walk(o.contains(.reverse) ? items.indices.reversed() : Array(items.indices), f) }
    open func enumerateObjects(at s: IndexSet, options o: NSEnumerationOptions = [], using f: @escaping (ObjectType, Int, UnsafeMutablePointer<ObjCBool>) -> Void) { walk(o.contains(.reverse) ? s.reversed() : Array(s), f) }
    private func walk(_ i: [Int], _ f: (ObjectType, Int, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); for k in i { f(items[k], k, &stop); if stop.boolValue { return } } }
    open func countOfAssets(with t: PHAssetMediaType) -> Int { items.count { ($0 as? PHAsset)?.mediaType == t } }
}

open class PHCollection: PHObject, @unchecked Sendable {
    open var localizedTitle: String? { nil }
    open var canContainAssets: Bool { true }
    open var canContainCollections: Bool { false }
    open var modificationDate: Date? { nil }
    /// What an app made may be changed in every way, what the phone collects by itself in none.
    open func canPerform(_ o: PHCollectionEditOperation) -> Bool { PHPhotoLibrary.sees }
    open override func value(forKey k: String) -> Any? { switch k { case "localizedTitle", "title": localizedTitle; case "localIdentifier": localIdentifier; default: super.value(forKey: k) } }
    static func found<T: PHCollection>(_ o: PHFetchOptions?, _ all: @escaping () -> [T]) -> PHFetchResult<T> {
        PHPhotoLibrary.ask()
        guard PHPhotoLibrary.sees else { return PHFetchResult([]) }
        return PHFetchResult(o) { o in
            var all = all().filter { o?.predicate?.evaluate(with: $0) ?? true }
            if let s = o?.sortDescriptors, !s.isEmpty { all = (all as NSArray).sortedArray(using: s) as! [T] }
            return all.first(o?.fetchLimit ?? 0)
        }
    }
    open class func fetchTopLevelUserCollections(with o: PHFetchOptions?) -> PHFetchResult<PHCollection> { found(o) { PHCollectionList.kids(of: Notes.top) } }
    open class func fetchCollections(in l: PHCollectionList, options o: PHFetchOptions?) -> PHFetchResult<PHCollection> { found(o) { l.all() } }
}
open class PHAssetCollection: PHCollection, @unchecked Sendable {
    public let assetCollectionType: PHAssetCollectionType, assetCollectionSubtype: PHAssetCollectionSubtype
    private let title: String?
    init(_ t: PHAssetCollectionType, _ s: PHAssetCollectionSubtype, _ title: String?, _ id: String) { (assetCollectionType, assetCollectionSubtype, self.title) = (t, s, title); super.init(id) }
    open override var localizedTitle: String? { title }
    open var estimatedAssetCount: Int { assetCollectionType == .album ? all().count : NSNotFound }
    open var startDate: Date? { all().compactMap(\.creationDate).min() }
    open var endDate: Date? { all().compactMap(\.creationDate).max() }
    open var approximateLocation: CLLocation? { nil }
    open var localizedLocationNames: [String] { [] }
    open override func value(forKey k: String) -> Any? { switch k { case "estimatedAssetCount": estimatedAssetCount; case "startDate": startDate; case "endDate": endDate; default: super.value(forKey: k) } }
    open override func canPerform(_ o: PHCollectionEditOperation) -> Bool { assetCollectionType == .album && super.canPerform(o) }
    private static let smart: [(PHAssetCollectionSubtype, String, (PHAsset) -> Bool)] = [
        (.smartAlbumUserLibrary, "Recents", { _ in true }), (.smartAlbumFavorites, "Favorites", { $0.isFavorite }), (.smartAlbumVideos, "Videos", { $0.mediaType == .video }), (.smartAlbumRecentlyAdded, "Recently Added", { ($0.addedDate ?? .distantPast).timeIntervalSinceNow > -30 * 86400 }), (.smartAlbumAnimated, "Animated", { $0.playbackStyle == .imageAnimated }), (.smartAlbumAllHidden, "Hidden", { $0.isHidden }),
        (.smartAlbumSelfPortraits, "Selfies", { _ in false }), (.smartAlbumLivePhotos, "Live Photos", { _ in false }), (.smartAlbumDepthEffect, "Portrait", { _ in false }), (.smartAlbumPanoramas, "Panoramas", { _ in false }), (.smartAlbumTimelapses, "Time-lapse", { _ in false }), (.smartAlbumSlomoVideos, "Slo-mo", { _ in false }), (.smartAlbumBursts, "Bursts", { _ in false }), (.smartAlbumScreenshots, "Screenshots", { _ in false }), (.smartAlbumLongExposures, "Long Exposure", { _ in false }), (.smartAlbumRAW, "RAW", { _ in false }), (.smartAlbumCinematic, "Cinematic", { _ in false }),
    ]
    func all() -> [PHAsset] {
        if assetCollectionType == .smartAlbum { let w = Self.smart.first { $0.0 == assetCollectionSubtype }; return Roll.shared.all().filter { w?.2($0) ?? false } }
        let names = Roll.shared.notes.albums.first { $0.id == localIdentifier }?.names ?? [], all = Dictionary(uniqueKeysWithValues: Roll.shared.all().map { ($0.name, $0) })
        return names.compactMap { all[$0] }
    }
    static func albums() -> [PHAssetCollection] { PHPhotoLibrary.sees ? Roll.shared.notes.albums.map { PHAssetCollection(.album, .albumRegular, $0.title, $0.id) } : [] }
    open class func fetchAssetCollections(with t: PHAssetCollectionType, subtype s: PHAssetCollectionSubtype, options o: PHFetchOptions?) -> PHFetchResult<PHAssetCollection> {
        found(o) { (t == .album ? albums() : t == .smartAlbum ? smart.map { PHAssetCollection(.smartAlbum, $0.0, $0.1, PHAsset.identifier("album \($0.0.rawValue)")) } : []).filter { s == .any || $0.assetCollectionSubtype == s } }
    }
    open class func fetchAssetCollections(withLocalIdentifiers i: [String], options o: PHFetchOptions?) -> PHFetchResult<PHAssetCollection> { found(o) { albums().filter { i.contains($0.localIdentifier) } } }
    open class func fetchAssetCollectionsContaining(_ a: PHAsset, with t: PHAssetCollectionType, options o: PHFetchOptions?) -> PHFetchResult<PHAssetCollection> { found(o) { albums().filter { t == .album && $0.all().contains(a) } } }
    open class func transientAssetCollection(with a: [PHAsset], title: String?) -> PHAssetCollection { Passing(a, title) }
    open class func transientAssetCollection(withAssetFetchResult r: PHFetchResult<PHAsset>, title: String?) -> PHAssetCollection { Passing(r.items, title) }
}
private final class Passing: PHAssetCollection, @unchecked Sendable { private let some: [PHAsset]; init(_ a: [PHAsset], _ t: String?) { some = a; super.init(.album, .albumRegular, t, UUID().uuidString) }; override func all() -> [PHAsset] { some } }

// MARK: The library

public protocol PHPhotoLibraryChangeObserver: NSObjectProtocol { func photoLibraryDidChange(_ c: PHChange) }
public protocol PHPhotoLibraryAvailabilityObserver: NSObjectProtocol { func photoLibraryDidBecomeUnavailable(_ l: PHPhotoLibrary) }
open class PHPhotoLibrary: NSObject, @unchecked Sendable {
    private static let one = PHPhotoLibrary()
    public class func shared() -> PHPhotoLibrary { one }
    private override init() {}
    static var sees: Bool { _Permissions.status("photos") == .granted }
    private static func adds(_ l: PHAccessLevel) -> Bool { l == .addOnly && !sees }
    open class func authorizationStatus(for l: PHAccessLevel) -> PHAuthorizationStatus { switch _Permissions.status(adds(l) ? "photos-add" : "photos") { case .undetermined: .notDetermined; case .denied: .denied; case .granted: .authorized } }
    open class func authorizationStatus() -> PHAuthorizationStatus { authorizationStatus(for: .readWrite) }
    private static func ask(_ l: PHAccessLevel, _ f: @escaping (Bool) -> Void) {
        if adds(l) { _Permissions.ask("photos-add", "Allow “%@” to add photos and videos to your photo library?", reason: "NSPhotoLibraryAddUsageDescription", otherwise: true, f) }
        else { _Permissions.ask("photos", "Would Like Full Access to Your Photo Library", reason: "NSPhotoLibraryUsageDescription", allow: "Allow Full Access", otherwise: true, f) }
    }
    /// Who only looks asks, too.
    static func ask() { if authorizationStatus() == .notDetermined { ask(.readWrite) { if $0 { shared().changed() } } } }
    open class func requestAuthorization(for l: PHAccessLevel, handler f: @escaping @Sendable (PHAuthorizationStatus) -> Void) { ask(l) { _ in let s = authorizationStatus(for: l); DispatchQueue.global().async { f(s) } } }
    open class func requestAuthorization(for l: PHAccessLevel) async -> PHAuthorizationStatus { await withCheckedContinuation { c in requestAuthorization(for: l) { c.resume(returning: $0) } } }
    open class func requestAuthorization(_ f: @escaping @Sendable (PHAuthorizationStatus) -> Void) { requestAuthorization(for: .readWrite, handler: f) }
    open var unavailabilityReason: (any Error)? { nil }

    private struct Observer { weak var one: (any PHPhotoLibraryChangeObserver)? }
    private let lock = NSRecursiveLock(), queue = DispatchQueue(label: "com.apple.photos.changes")
    private var observers: [Observer] = []
    private struct Reader { weak var one: (any PHPhotoLibraryPersistentChangesObserver)? }
    private var readers: [Reader] = []
    open func register(_ o: any PHPhotoLibraryPersistentChangesObserver) { Teller.shared.start(); lock.withLock { readers.append(Reader(one: o)) } }
    open func unregisterPersistentChangesObserver(_ o: any PHPhotoLibraryPersistentChangesObserver) { lock.withLock { readers.removeAll { $0.one == nil || $0.one === o } } }
    open func register(_ o: any PHPhotoLibraryChangeObserver) { lock.withLock { observers.append(Observer(one: o)) } }
    open func unregisterChangeObserver(_ o: any PHPhotoLibraryChangeObserver) { lock.withLock { observers.removeAll { $0.one == nil || $0.one === o } } }
    open func register(_ o: any PHPhotoLibraryAvailabilityObserver) {}
    open func unregisterAvailabilityObserver(_ o: any PHPhotoLibraryAvailabilityObserver) {}
    fileprivate func changed() {
        Teller.shared.look()
        let (all, readers) = lock.withLock { (observers.compactMap(\.one), readers.compactMap(\.one)) }
        if !all.isEmpty || !readers.isEmpty { queue.async { let c = PHChange(); for o in all { o.photoLibraryDidChange(c) }; for o in readers { o.photoLibraryPersistentChangesDidUpdate(self) } } }
    }

    private func change(_ f: () -> Void) throws {
        let b = Batch()
        Batch.now.withLock { $0 = b }
        f()
        Batch.now.withLock { $0 = nil }
        guard b.needsAll ? Self.sees : Self.sees || Self.authorizationStatus(for: .addOnly) == .authorized else { throw PHPhotosError(.accessUserDenied) }
        if !b.gone.isEmpty, let show = _Permissions.show {
            let n = b.gone.count, name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "", answered = DispatchSemaphore(value: 0)
            nonisolated(unsafe) var yes = false
            precondition(!Thread.isMainThread, "performChangesAndWait must not be called from the main thread while it asks")
            DispatchQueue.main.async { show("photos-delete", "Allow “\(name)” to delete \(n == 1 ? "this photo" : "\(n) photos")?", "\(n == 1 ? "This photo" : "These photos") will be deleted from iCloud Photos on all your devices.", ["Don’t Allow", "Delete"]) { yes = $0 == 1; answered.signal() } }
            answered.wait()
            if !yes { throw PHPhotosError(.userCancelled) }
        }
        try b.end()
        changed()
    }
    open func performChanges(_ f: @escaping @Sendable () -> Void, completionHandler done: (@Sendable (Bool, (any Error)?) -> Void)? = nil) { queue.async { do { try self.change(f); done?(true, nil) } catch { done?(false, error) } } }
    open func performChanges(_ f: @escaping @Sendable () -> Void) async throws { try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in performChanges(f) { _, e in if let e { c.resume(throwing: e) } else { c.resume() } } } }
    open func performChangesAndWait(_ f: @escaping () -> Void) throws { try change(f) }
}
/// What is different: each list is asked for once more and laid beside the one from before.
open class PHChange: NSObject, @unchecked Sendable {
    open func changeDetails<T: PHObject>(for o: T) -> PHObjectChangeDetails<T>? {
        let all: [PHObject] = o is PHAsset ? Roll.shared.all() : o is PHCollectionList ? PHCollectionList.folders() : PHAssetCollection.albums()
        guard let now = all.first(where: { $0 == o }) as? T else { return o is PHAsset || (o as? PHAssetCollection)?.assetCollectionType == .album || (o as? PHCollectionList)?.collectionListType == .folder ? PHObjectChangeDetails(o, nil) : nil }
        return o.isOther(now) ? PHObjectChangeDetails(o, now) : nil
    }
    open func changeDetails<T: PHObject>(for r: PHFetchResult<T>) -> PHFetchResultChangeDetails<T>? {
        let d = PHFetchResultChangeDetails(r, r.now())
        return d.isSame ? nil : d
    }
}
open class PHObjectChangeDetails<T: PHObject>: NSObject, @unchecked Sendable { public let objectBeforeChanges: T, objectAfterChanges: T?; init(_ a: T, _ b: T?) { (objectBeforeChanges, objectAfterChanges) = (a, b) }; open var objectWasDeleted: Bool { objectAfterChanges == nil }; open var assetContentChanged: Bool { false } }
open class PHFetchResultChangeDetails<T: PHObject>: NSObject, @unchecked Sendable {
    public let fetchResultBeforeChanges: PHFetchResult<T>, fetchResultAfterChanges: PHFetchResult<T>
    /// An app that lays two lists side by side itself says which are others.
    private let said: [T]?
    init(_ a: PHFetchResult<T>, _ b: PHFetchResult<T>, _ said: [T]? = nil) { (fetchResultBeforeChanges, fetchResultAfterChanges, self.said) = (a, b, said) }
    public convenience init(from a: PHFetchResult<T>, to b: PHFetchResult<T>, changedObjects c: [T]) { self.init(a, b, c) }
    public convenience init(fromFetchResult a: PHFetchResult<T>, toFetchResult b: PHFetchResult<T>, changedObjects c: [T]) { self.init(a, b, c) }
    private func others(_ a: PHFetchResult<T>, _ b: PHFetchResult<T>) -> IndexSet { let has = Set(b.items); return IndexSet(a.items.indices.filter { !has.contains(a.items[$0]) }) }
    /// An app that didn't want them gets the whole new one, and nothing of what became of the old one.
    open var hasIncrementalChanges: Bool { fetchResultBeforeChanges.tellsSteps }
    /// From where to where, once what is gone is gone and what is new is there: one after the other.
    private var moves: [(Int, Int)] {
        let end = fetchResultAfterChanges.items, new = others(fetchResultAfterChanges, fetchResultBeforeChanges), gone = others(fetchResultBeforeChanges, fetchResultAfterChanges)
        var now = fetchResultBeforeChanges.items.enumerated().filter { !gone.contains($0.offset) }.map(\.element), out: [(Int, Int)] = []
        for i in new { now.insert(end[i], at: min(i, now.count)) }
        for i in end.indices where now[i] != end[i] { let from = now.firstIndex(of: end[i])!; now.insert(now.remove(at: from), at: i); out.append((from, i)) }
        return out
    }
    open var hasMoves: Bool { hasIncrementalChanges && !moves.isEmpty }
    open var removedIndexes: IndexSet? { hasIncrementalChanges ? others(fetchResultBeforeChanges, fetchResultAfterChanges) : nil }
    open var insertedIndexes: IndexSet? { hasIncrementalChanges ? others(fetchResultAfterChanges, fetchResultBeforeChanges) : nil }
    open var changedIndexes: IndexSet? { guard hasIncrementalChanges else { return nil }; if let said { return IndexSet(fetchResultAfterChanges.items.indices.filter { said.contains(fetchResultAfterChanges.items[$0]) }) }; let old = Dictionary(uniqueKeysWithValues: fetchResultBeforeChanges.items.map { ($0.localIdentifier, $0) }); return IndexSet(fetchResultAfterChanges.items.indices.filter { i in let n = fetchResultAfterChanges.items[i]; return old[n.localIdentifier]?.isOther(n) ?? false }) }
    open var removedObjects: [T] { fetchResultBeforeChanges.objects(at: removedIndexes ?? []) }
    open var insertedObjects: [T] { fetchResultAfterChanges.objects(at: insertedIndexes ?? []) }
    open var changedObjects: [T] { fetchResultAfterChanges.objects(at: changedIndexes ?? []) }
    open func enumerateMoves(_ f: @escaping (Int, Int) -> Void) { if hasIncrementalChanges { moves.forEach(f) } }
    var isSame: Bool { guard hasIncrementalChanges else { return fetchResultBeforeChanges.items == fetchResultAfterChanges.items }; return removedIndexes!.isEmpty && insertedIndexes!.isEmpty && changedIndexes!.isEmpty && !hasMoves }
}
