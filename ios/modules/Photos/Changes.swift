import AVFoundation
import CoreLocation
import ImageIO
import Synchronization
import UIKit

// What is asked for between the two ends of `performChanges`, and done when it is over.

final class Batch: @unchecked Sendable {
    static let now = Mutex<Batch?>(nil)
    /// In what order they were asked for
    var steps: [(inout Notes) throws -> Void] = [], gone: [PHAsset] = [], needsAll = false
    static func add(all: Bool = true, _ f: @escaping (inout Notes) throws -> Void) { let b = here(); b.steps.append(f); b.needsAll = b.needsAll || all }
    static func here() -> Batch { guard let b = now.withLock({ $0 }) else { preconditionFailure("*** Terminating app due to uncaught exception 'NSInternalInconsistencyException', reason: 'This method can only be called from inside of -[PHPhotoLibrary performChanges:completionHandler:] or -[PHPhotoLibrary performChangesAndWait:error:]'") }; return b }
    func end() throws { var n = Roll.shared.notes; for s in steps { try s(&n) }; n.ones = n.ones.filter { !$0.value.isPlain }; Roll.shared.notes = n }
}
open class PHChangeRequest: NSObject, @unchecked Sendable {
    /// What an app hands over as an array or as what it has found
    class func objects(_ a: any NSFastEnumeration) -> [PHObject] { (a as? NSArray)?.compactMap { $0 as? PHObject } ?? (a as? PHFetchResult<PHAsset>)?.items ?? (a as? PHFetchResult<PHAssetCollection>)?.items ?? (a as? PHFetchResult<PHCollection>)?.items ?? (a as? PHFetchResult<PHCollectionList>)?.items ?? [] }
}
open class PHAssetChangeRequest: PHChangeRequest, @unchecked Sendable {
    private let asset: PHAsset?
    /// The name of its file
    private(set) var name: String
    func rename(_ ending: String?) { if let ending, !ending.isEmpty { name = (name as NSString).deletingPathExtension + "." + ending.uppercased() } }
    open var creationDate: Date? { didSet { let (n, v) = (name, creationDate); Batch.add(all: asset != nil) { $0.ones[n, default: .init()].made = v } } }
    open var location: CLLocation? { didSet { let (n, v) = (name, location); Batch.add(all: asset != nil) { $0.ones[n, default: .init()].place = v.map { [$0.coordinate.latitude, $0.coordinate.longitude] } } } }
    open var isFavorite: Bool { didSet { let (n, v) = (name, isFavorite); Batch.add(all: asset != nil) { $0.ones[n, default: .init()].favorite = v } } }
    open var isHidden: Bool { didSet { let (n, v) = (name, isHidden); Batch.add(all: asset != nil) { $0.ones[n, default: .init()].hidden = v } } }
    private func note(_ f: @escaping (inout Notes.One) -> Void) { let n = name; Batch.add(all: asset != nil) { f(&$0.ones[n, default: .init()]) } }
    open var rating: PHAsset.Rating { didSet { let v = rating; note { $0.stars = v == .unset ? nil : v.rawValue } } }
    open var caption: String? { didSet { let v = caption; note { $0.caption = v } } }
    open func addKeyword(_ k: String) { note { if $0.words?.contains(k) != true { $0.words = ($0.words ?? []) + [k] } } }
    open func removeKeyword(_ k: String) { note { o in o.words?.removeAll { $0 == k }; if o.words?.isEmpty == true { o.words = nil } } }
    open func setLivePhotoVideoPlaybackEnabled(_ on: Bool) { unready("a Live Photo that stands still, or moves again") }
    /// What an edit has made takes the place of what was there, which is kept: the next edit begins with it, or the library goes back to it.
    open var contentEditingOutput: PHContentEditingOutput? {
        didSet {
            guard let o = contentEditingOutput else { return }
            let (n, made) = (name, asset?.creationDate), file = Roll.folder.appendingPathComponent(n), first = Roll.originals.appendingPathComponent(n)
            Batch.add(all: asset != nil) { notes in
                do {
                    let d = try Data(contentsOf: o.url)
                    if notes.ones[n]?.edit == nil { try FileManager.default.createDirectory(at: Roll.originals, withIntermediateDirectories: true); try? FileManager.default.removeItem(at: first); try FileManager.default.copyItem(at: file, to: first) }
                    try d.write(to: file)
                    let a = o.adjustmentData
                    // Its file is from now. The picture is as old as before.
                    notes.ones[n, default: .init()].edit = .init(format: a?.formatIdentifier ?? "", version: a?.formatVersion ?? "", data: a?.data ?? Data(), at: Date())
                    if notes.ones[n]?.made == nil { notes.ones[n]?.made = made }
                } catch { throw PHPhotosError(.invalidResource, userInfo: [NSUnderlyingErrorKey: error]) }
            }
        }
    }
    open func revertAssetContentToOriginal() {
        let n = name
        Batch.add { notes in
            guard notes.ones[n]?.edit != nil else { return }
            try Data(contentsOf: Roll.originals.appendingPathComponent(n)).write(to: Roll.folder.appendingPathComponent(n))
            try? FileManager.default.removeItem(at: Roll.originals.appendingPathComponent(n))
            notes.ones[n]?.edit = nil
        }
    }
    open func revertAssetContent(to c: PHAsset.OriginalResourceChoice) { if c == .raw { unready("the raw one of two originals") }; revertAssetContentToOriginal() }
    public convenience init(forAsset a: PHAsset) { self.init(for: a) }
    public init(for a: PHAsset) { (asset, name, creationDate, location, isFavorite, isHidden, rating, caption) = (a, a.name, a.creationDate, a.location, a.isFavorite, a.isHidden, a.rating, a.note.caption) }
    required public init(_new ending: String) {
        let all = Set((try? FileManager.default.contentsOfDirectory(atPath: Roll.folder.path)) ?? []).union(Self.names.withLock { $0 })
        var k = 1
        while all.contains(where: { $0.hasPrefix(Self.number(k) + ".") }) { k += 1 }
        let n = Self.number(k) + "." + ending
        Self.names.withLock { _ = $0.insert(n) }
        (asset, name, isFavorite, isHidden, rating) = (nil, n, false, false, .unset)
    }
    /// Those that are on their way
    private static let names = Mutex<Set<String>>([])
    private static func number(_ k: Int) -> String { "IMG_" + String(repeating: "0", count: max(0, 4 - String(k).count)) + String(k) }
    open var placeholderForCreatedAsset: PHObjectPlaceholder? { asset == nil ? PHObjectPlaceholder(PHAsset.identifier(name)) : nil }
    func write(_ d: @escaping () throws -> Data) {
        let n = name
        Batch.add(all: false) { _ in
            do {
                let data = try d()
                try FileManager.default.createDirectory(at: Roll.folder, withIntermediateDirectories: true)
                try data.write(to: Roll.folder.appendingPathComponent(n))
            } catch { throw PHPhotosError(.invalidResource, userInfo: [NSUnderlyingErrorKey: error]) }
        }
    }
    /// In a picture's own file: one without see-through parts is a JPEG.
    open class func creationRequestForAsset(from i: UIImage) -> Self {
        let clear = i.cgImage.map { ![.none, .noneSkipFirst, .noneSkipLast].contains($0.alphaInfo) } ?? true, r = Self(_new: clear ? "PNG" : "JPG")
        r.write { guard let d = clear ? i.pngData() : i.jpegData(compressionQuality: 0.9) else { throw PHPhotosError(.invalidResource) }; return d }
        return r
    }
    private class func file(_ u: URL) -> Self? { let r = Self(_new: u.pathExtension.uppercased()); r.write { try Data(contentsOf: u) }; return r }
    open class func creationRequestForAssetFromImage(atFileURL u: URL) -> Self? { file(u) }
    open class func creationRequestForAssetFromVideo(atFileURL u: URL) -> Self? { file(u) }
    open class func deleteAssets(_ a: any NSFastEnumeration) {
        let all = objects(a).compactMap { $0 as? PHAsset }
        Batch.here().gone += all
        Batch.add { n in for a in all { try FileManager.default.removeItem(at: a.url); try? FileManager.default.removeItem(at: Roll.originals.appendingPathComponent(a.name)); n.ones[a.name] = nil; for k in n.albums.indices { n.albums[k].names.removeAll { $0 == a.name } } } }
    }
}
/// One that is made out of files
open class PHAssetCreationRequest: PHAssetChangeRequest, @unchecked Sendable {
    private var hasOne = false
    open var originalResourceChoice = PHAsset.OriginalResourceChoice.compressed { didSet { if originalResourceChoice == .raw { unready("the raw one of two originals") } } }
    open class func forAsset() -> Self { Self(_new: "JPG") }
    open class func supportsAssetResourceTypes(_ t: [NSNumber]) -> Bool { t.allSatisfy { [1, 2].contains($0.intValue) } }
    private func add(_ t: PHAssetResourceType, _ d: @escaping () throws -> Data) {
        guard t == .photo || t == .video else { unready("a \(t) among the files of a photo") }
        precondition(!hasOne, "only one file of a photo")
        hasOne = true
        write(d)
    }
    open func addResource(with t: PHAssetResourceType, data: Data, options o: PHAssetResourceCreationOptions?) { rename(o?.originalFilename.map { ($0 as NSString).pathExtension } ?? (o?.contentType ?? UTType(data))?.preferredFilenameExtension); add(t) { data } }
    open func addResource(with t: PHAssetResourceType, fileURL u: URL, options o: PHAssetResourceCreationOptions?) { rename(u.pathExtension); add(t) { let d = try Data(contentsOf: u); if o?.shouldMoveFile == true { try? FileManager.default.removeItem(at: u) }; return d } }
}
open class PHAssetResourceCreationOptions: NSObject, @unchecked Sendable { open var originalFilename: String?, uniformTypeIdentifier: String?, shouldMoveFile = false; open var contentType: UTType? { get { uniformTypeIdentifier.flatMap { UTType($0) } } set { uniformTypeIdentifier = newValue?.identifier } }; public override init() { super.init() } }
extension UTType {
    /// By the first bytes of a picture
    init?(_ d: Data) { guard let t = CGImageSourceCreateWithData(d as CFData, nil).flatMap(CGImageSourceGetType) else { return nil }; self.init(t as String) }
}
open class PHAssetCollectionChangeRequest: PHChangeRequest, @unchecked Sendable {
    private let id: String, isNew: Bool
    open var title: String { didSet { change { [title] in $0.title = title } } }
    private init(_ i: String, _ t: String, _ n: Bool) { (id, title, isNew) = (i, t, n) }
    private func change(_ f: @escaping (inout Notes.Album) -> Void) { let id = id; Batch.add { n in guard let k = n.albums.firstIndex(where: { $0.id == id }) else { throw PHPhotosError(.identifierNotFound) }; f(&n.albums[k]) } }
    open class func creationRequestForAssetCollection(withTitle t: String) -> PHAssetCollectionChangeRequest {
        let id = UUID().uuidString + "/L0/040"
        Batch.add { $0.albums.append(Notes.Album(id: id, title: t, names: [])) }
        return PHAssetCollectionChangeRequest(id, t, true)
    }
    public convenience init?(for c: PHAssetCollection) { guard c.assetCollectionType == .album else { return nil }; self.init(c.localIdentifier, c.localizedTitle ?? "", false) }
    public convenience init?(for c: PHAssetCollection, assets: PHFetchResult<PHAsset>) { self.init(for: c) }
    public convenience init?(forAssetCollection c: PHAssetCollection) { self.init(for: c) }
    public convenience init?(forAssetCollection c: PHAssetCollection, assets: PHFetchResult<PHAsset>?) { self.init(for: c) }
    open var placeholderForCreatedAssetCollection: PHObjectPlaceholder { PHObjectPlaceholder(id) }
    open class func deleteAssetCollections(_ a: any NSFastEnumeration) { let ids = Set(objects(a).map(\.localIdentifier)); Batch.add { for i in ids { $0.drop(i) } } }
    /// Those that are made in the same change have only their place.
    private func put(_ a: any NSFastEnumeration, _ f: @escaping (inout [String], [String]) -> Void) {
        let ids = Self.objects(a).map(\.localIdentifier)
        change { album in let all = Dictionary(((try? FileManager.default.contentsOfDirectory(atPath: Roll.folder.path)) ?? []).map { (PHAsset.identifier($0), $0) }, uniquingKeysWith: { a, _ in a }); f(&album.names, ids.compactMap { all[$0] }) }
    }
    open func addAssets(_ a: any NSFastEnumeration) { put(a) { all, new in all += new.filter { !all.contains($0) } } }
    open func insertAssets(_ a: any NSFastEnumeration, at i: IndexSet) { put(a) { all, new in for (k, n) in zip(i, new) { all.insert(n, at: min(k, all.count)) } } }
    open func removeAssets(_ a: any NSFastEnumeration) { put(a) { all, old in all.removeAll { old.contains($0) } } }
    open func removeAssets(at i: IndexSet) { change { a in for k in i.reversed() where a.names.indices.contains(k) { a.names.remove(at: k) } } }
    open func replaceAssets(at i: IndexSet, withAssets a: any NSFastEnumeration) { put(a) { all, new in for (k, n) in zip(i, new) where all.indices.contains(k) { all[k] = n } } }
    open func moveAssets(at i: IndexSet, to: Int) { change { a in let some = i.filter(a.names.indices.contains).map { a.names[$0] }; a.names.removeAll { some.contains($0) }; a.names.insert(contentsOf: some, at: min(to, a.names.count)) } }
}

// MARK: Editing

open class PHAdjustmentData: NSObject, @unchecked Sendable { public let formatIdentifier: String, formatVersion: String, data: Data; public init(formatIdentifier: String, formatVersion: String, data: Data) { (self.formatIdentifier, self.formatVersion, self.data) = (formatIdentifier, formatVersion, data) } }
open class PHContentEditingInputRequestOptions: NSObject, @unchecked Sendable { open var canHandleAdjustmentData: (PHAdjustmentData) -> Bool = { _ in false }, isNetworkAccessAllowed = false, skipsDisplaySizeImage = false, originalResourceChoice = PHAsset.OriginalResourceChoice.compressed, progressHandler: ((Double, UnsafeMutablePointer<ObjCBool>) -> Void)?; public override init() { super.init() } }
open class PHContentEditingInput: NSObject, @unchecked Sendable {
    let asset: PHAsset
    /// Who can read what an app said of the last edit gets the picture from before it, and edits that one. Everyone else gets what the edit has made.
    public let adjustmentData: PHAdjustmentData?
    private let url: URL, isSmallLeftOut: Bool
    init(_ a: PHAsset, _ o: PHContentEditingInputRequestOptions?) {
        let d = a.note.edit.map { PHAdjustmentData(formatIdentifier: $0.format, formatVersion: $0.version, data: $0.data) }
        (asset, adjustmentData, isSmallLeftOut) = (a, d.flatMap { o?.canHandleAdjustmentData($0) == true ? $0 : nil }, o?.skipsDisplaySizeImage == true)
        url = adjustmentData == nil ? a.url : a.original
    }
    open var mediaType: PHAssetMediaType { asset.mediaType }
    open var mediaSubtypes: PHAssetMediaSubtype { asset.mediaSubtypes }
    open var playbackStyle: PHAsset.PlaybackStyle { asset.playbackStyle }
    open var creationDate: Date? { asset.creationDate }
    open var location: CLLocation? { asset.location }
    open var uniformTypeIdentifier: String? { asset.type.identifier }
    open var contentType: UTType { asset.type }
    private var picture: UIImage? { mediaType == .image ? UIImage(contentsOfFile: url.path) : nil }
    open var displaySizeImage: UIImage? { isSmallLeftOut ? nil : picture }
    open var fullSizeImageURL: URL? { mediaType == .image ? url : nil }
    open var fullSizeImageOrientation: Int32 { Int32(picture.map { switch $0.imageOrientation { case .up: 1; case .upMirrored: 2; case .down: 3; case .downMirrored: 4; case .leftMirrored: 5; case .right: 6; case .rightMirrored: 7; case .left: 8 } } ?? 0) }
    open var audiovisualAsset: AVAsset? { mediaType == .video ? AVURLAsset(url: url) : nil }
    open var livePhoto: PHLivePhoto? { nil }
}
open class PHContentEditingOutput: NSObject, @unchecked Sendable {
    /// The one that the app has asked for last
    fileprivate var url: URL
    private let base = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), isFilm: Bool
    public var renderedContentURL: URL { url }
    open var adjustmentData: PHAdjustmentData?
    private init(film: Bool) { isFilm = film; url = base.appendingPathExtension(film ? "mov" : "jpg") }
    public convenience init(contentEditingInput i: PHContentEditingInput) { self.init(film: i.mediaType == .video) }
    public convenience init(placeholderForCreatedAsset: PHObjectPlaceholder) { self.init(film: false) }
    open var defaultRenderedContentType: UTType? { isFilm ? .quickTimeMovie : .jpeg }
    open var supportedRenderedContentTypes: [UTType] { isFilm ? [.quickTimeMovie] : [.jpeg, .heic] }
    open func renderedContentURL(for t: UTType) throws -> URL {
        guard supportedRenderedContentTypes.contains(t) else { throw PHPhotosError(.changeNotSupported) }
        url = base.appendingPathExtension(t == .quickTimeMovie ? "mov" : t == .jpeg ? "jpg" : "heic")
        return url
    }
}
public typealias PHContentEditingInputRequestID = Int
public let PHContentEditingInputResultIsInCloudKey = "PHContentEditingInputResultIsInCloudKey", PHContentEditingInputCancelledKey = "PHContentEditingInputCancelledKey", PHContentEditingInputErrorKey = "PHContentEditingInputErrorKey"
extension PHAsset {
    @discardableResult public func requestContentEditingInput(with o: PHContentEditingInputRequestOptions?, completionHandler f: @escaping (PHContentEditingInput?, [AnyHashable: Any]) -> Void) -> PHContentEditingInputRequestID { let i = PHContentEditingInput(self, o); DispatchQueue.main.async { f(i, [:]) }; return Int(PHImageManager.next()) }
    public func cancelContentEditingInputRequest(_ i: PHContentEditingInputRequestID) {}
}
