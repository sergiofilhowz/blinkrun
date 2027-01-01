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
open class PHChangeRequest: NSObject, @unchecked Sendable {}
open class PHAssetChangeRequest: PHChangeRequest, @unchecked Sendable {
    private let asset: PHAsset?
    /// The name of its file
    private(set) var name: String
    func rename(_ ending: String?) { if let ending, !ending.isEmpty { name = (name as NSString).deletingPathExtension + "." + ending.uppercased() } }
    open var creationDate: Date? { didSet { let (n, v) = (name, creationDate); Batch.add(all: asset != nil) { $0.ones[n, default: .init()].made = v } } }
    open var location: CLLocation? { didSet { let (n, v) = (name, location); Batch.add(all: asset != nil) { $0.ones[n, default: .init()].place = v.map { [$0.coordinate.latitude, $0.coordinate.longitude] } } } }
    open var isFavorite: Bool { didSet { let (n, v) = (name, isFavorite); Batch.add(all: asset != nil) { $0.ones[n, default: .init()].favorite = v } } }
    open var isHidden: Bool { didSet { let (n, v) = (name, isHidden); Batch.add(all: asset != nil) { $0.ones[n, default: .init()].hidden = v } } }
    /// What an edit has made takes the place of what was there.
    open var contentEditingOutput: PHContentEditingOutput? {
        didSet { if let o = contentEditingOutput, let asset { Batch.add { _ in do { try Data(contentsOf: o.renderedContentURL).write(to: asset.url) } catch { throw PHPhotosError(.invalidResource, userInfo: [NSUnderlyingErrorKey: error]) } } } }
    }
    public init(for a: PHAsset) { (asset, name, creationDate, location, isFavorite, isHidden) = (a, a.name, a.creationDate, a.location, a.isFavorite, a.isHidden) }
    required public init(_new ending: String) {
        let all = Set((try? FileManager.default.contentsOfDirectory(atPath: Roll.folder.path)) ?? []).union(Self.names.withLock { $0 })
        var k = 1
        while all.contains(where: { $0.hasPrefix(Self.number(k) + ".") }) { k += 1 }
        let n = Self.number(k) + "." + ending
        Self.names.withLock { _ = $0.insert(n) }
        (asset, name, isFavorite, isHidden) = (nil, n, false, false)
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
        let all = (a as? NSArray)?.compactMap { $0 as? PHAsset } ?? (a as? PHFetchResult<PHAsset>)?.items ?? []
        Batch.here().gone += all
        Batch.add { n in for a in all { try FileManager.default.removeItem(at: a.url); n.ones[a.name] = nil; for k in n.albums.indices { n.albums[k].names.removeAll { $0 == a.name } } } }
    }
    open func revertAssetContentToOriginal() {}
}
/// One that is made out of files
open class PHAssetCreationRequest: PHAssetChangeRequest, @unchecked Sendable {
    private var hasOne = false
    open class func forAsset() -> Self { Self(_new: "JPG") }
    open class func supportsAssetResourceTypes(_ t: [NSNumber]) -> Bool { t.allSatisfy { [1, 2].contains($0.intValue) } }
    private func add(_ t: PHAssetResourceType, _ d: @escaping () throws -> Data) {
        guard t == .photo || t == .video else { unready("a \(t) among the files of a photo") }
        precondition(!hasOne, "only one file of a photo")
        hasOne = true
        write(d)
    }
    open func addResource(with t: PHAssetResourceType, data: Data, options o: PHAssetResourceCreationOptions?) { rename(o?.originalFilename.map { ($0 as NSString).pathExtension } ?? UTType(data)?.preferredFilenameExtension); add(t) { data } }
    open func addResource(with t: PHAssetResourceType, fileURL u: URL, options o: PHAssetResourceCreationOptions?) { rename(u.pathExtension); add(t) { let d = try Data(contentsOf: u); if o?.shouldMoveFile == true { try? FileManager.default.removeItem(at: u) }; return d } }
}
open class PHAssetResourceCreationOptions: NSObject, @unchecked Sendable { open var originalFilename: String?, uniformTypeIdentifier: String?, shouldMoveFile = false; public override init() { super.init() } }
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
    open var placeholderForCreatedAssetCollection: PHObjectPlaceholder { PHObjectPlaceholder(id) }
    open class func deleteAssetCollections(_ a: any NSFastEnumeration) { let ids = Set(given(a).map(\.localIdentifier)); Batch.add { $0.albums.removeAll { ids.contains($0.id) } } }
    private class func given(_ a: any NSFastEnumeration) -> [PHObject] { (a as? NSArray)?.compactMap { $0 as? PHObject } ?? (a as? PHFetchResult<PHAsset>)?.items ?? (a as? PHFetchResult<PHAssetCollection>)?.items ?? [] }
    /// Those that are made in the same change have only their place.
    private func put(_ a: any NSFastEnumeration, _ f: @escaping (inout [String], [String]) -> Void) {
        let ids = Self.given(a).map(\.localIdentifier)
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
open class PHContentEditingInputRequestOptions: NSObject, @unchecked Sendable { open var canHandleAdjustmentData: (PHAdjustmentData) -> Bool = { _ in false }, isNetworkAccessAllowed = false, progressHandler: ((Double, UnsafeMutablePointer<ObjCBool>) -> Void)?; public override init() { super.init() } }
open class PHContentEditingInput: NSObject, @unchecked Sendable {
    let asset: PHAsset
    init(_ a: PHAsset) { asset = a }
    open var mediaType: PHAssetMediaType { asset.mediaType }
    open var mediaSubtypes: PHAssetMediaSubtype { asset.mediaSubtypes }
    open var playbackStyle: PHAssetPlaybackStyle { asset.playbackStyle }
    open var creationDate: Date? { asset.creationDate }
    open var location: CLLocation? { asset.location }
    open var uniformTypeIdentifier: String? { asset.type.identifier }
    open var contentType: UTType { asset.type }
    open var adjustmentData: PHAdjustmentData? { nil }
    open var displaySizeImage: UIImage? { UIImage(contentsOfFile: asset.url.path) }
    open var fullSizeImageURL: URL? { mediaType == .image ? asset.url : nil }
    open var fullSizeImageOrientation: Int32 { Int32(displaySizeImage.map { switch $0.imageOrientation { case .up: 1; case .upMirrored: 2; case .down: 3; case .downMirrored: 4; case .leftMirrored: 5; case .right: 6; case .rightMirrored: 7; case .left: 8 } } ?? 0) }
    open var audiovisualAsset: AVAsset? { mediaType == .video ? AVURLAsset(url: asset.url) : nil }
    open var livePhoto: PHLivePhoto? { nil }
}
open class PHContentEditingOutput: NSObject, @unchecked Sendable {
    public let renderedContentURL: URL
    open var adjustmentData: PHAdjustmentData?
    public init(contentEditingInput i: PHContentEditingInput) { renderedContentURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "." + (i.mediaType == .video ? "mov" : "jpg")) }
}
public typealias PHContentEditingInputRequestID = Int
public let PHContentEditingInputResultIsInCloudKey = "PHContentEditingInputResultIsInCloudKey", PHContentEditingInputCancelledKey = "PHContentEditingInputCancelledKey", PHContentEditingInputErrorKey = "PHContentEditingInputErrorKey"
extension PHAsset {
    @discardableResult public func requestContentEditingInput(with o: PHContentEditingInputRequestOptions?, completionHandler f: @escaping (PHContentEditingInput?, [AnyHashable: Any]) -> Void) -> PHContentEditingInputRequestID { let i = PHContentEditingInput(self); DispatchQueue.main.async { f(i, [:]) }; return Int(PHImageManager.next()) }
    public func cancelContentEditingInputRequest(_ i: PHContentEditingInputRequestID) {}
}
