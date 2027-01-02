import Foundation

// Folders of albums, which may have folders in them. Each album is in one of them, or at the top.

@_foreign("PHCollectionListType") public enum PHCollectionListType: Int, Sendable { case momentList = 1, folder, smartFolder }
@_foreign("PHCollectionListSubtype") public enum PHCollectionListSubtype: Int, Sendable { case momentListCluster = 1, momentListYear, rootFolder = 99, regularFolder = 100, smartFolderEvents = 200, smartFolderFaces; case any = 9223372036854775807 }
@_foreign("PHCollectionEditOperation") public enum PHCollectionEditOperation: Int, Sendable { case deleteContent = 1, removeContent, addContent, createContent, rearrangeContent, delete, rename }

extension Notes {
    struct Folder: Codable { let id: String; var title: String, kids: [String] }
    static let top = "00000000-0000-0000-0000-000000000000/L0/020"
    /// Whatever is in no folder is at the top, behind what was put there in an order.
    func kids(_ id: String) -> [String] {
        let all = folders ?? [], there = albums.map(\.id) + all.map(\.id).filter { $0 != Self.top }, own = (all.first { $0.id == id }?.kids ?? []).filter(there.contains)
        guard id == Self.top else { return own }
        let placed = Set(all.flatMap(\.kids))
        return own + there.filter { !placed.contains($0) }
    }
    /// What is in a folder from now on. What comes from another one leaves that.
    mutating func put(_ kids: [String], in id: String) throws {
        var all = folders ?? []
        if id == Self.top, !all.contains(where: { $0.id == id }) { all.append(Folder(id: id, title: "", kids: [])) }
        guard all.contains(where: { $0.id == id }) else { throw PHPhotosError(.identifierNotFound) }
        for k in all.indices { if all[k].id == id { all[k].kids = kids } else { all[k].kids.removeAll(where: kids.contains) } }
        folders = all
    }
    /// A folder goes with all that is in it. The pictures stay.
    mutating func drop(_ id: String) {
        for k in kids(id) { drop(k) }
        albums.removeAll { $0.id == id }
        folders?.removeAll { $0.id == id }
        for k in (folders ?? []).indices { folders![k].kids.removeAll { $0 == id } }
    }
}

open class PHCollectionList: PHCollection, @unchecked Sendable {
    public let collectionListType: PHCollectionListType, collectionListSubtype: PHCollectionListSubtype
    private let title: String?
    init(_ t: PHCollectionListType, _ s: PHCollectionListSubtype, _ title: String?, _ id: String) { (collectionListType, collectionListSubtype, self.title) = (t, s, title); super.init(id) }
    open override var localizedTitle: String? { title }
    open override var canContainAssets: Bool { false }
    open override var canContainCollections: Bool { true }
    private var dates: [Date] { all().flatMap { c -> [Date] in let (a, b) = (c as? PHAssetCollection).map { ($0.startDate, $0.endDate) } ?? ((c as! PHCollectionList).startDate, (c as! PHCollectionList).endDate); return [a, b].compactMap { $0 } } }
    open var startDate: Date? { dates.min() }
    open var endDate: Date? { dates.max() }
    open var localizedLocationNames: [String] { [] }
    func all() -> [PHCollection] { Self.kids(of: localIdentifier) }

    static func kids(of id: String) -> [PHCollection] {
        let n = Roll.shared.notes
        return n.kids(id).compactMap { k in n.albums.first { $0.id == k }.map { PHAssetCollection(.album, .albumRegular, $0.title, $0.id) } ?? n.folders?.first { $0.id == k }.map { PHCollectionList(.folder, .regularFolder, $0.title, $0.id) } }
    }
    static func folders() -> [PHCollectionList] { (Roll.shared.notes.folders ?? []).filter { $0.id != Notes.top }.map { PHCollectionList(.folder, .regularFolder, $0.title, $0.id) } }
    private static var top: PHCollectionList { PHCollectionList(.folder, .rootFolder, nil, Notes.top) }
    open class func fetchCollectionLists(with t: PHCollectionListType, subtype s: PHCollectionListSubtype, options o: PHFetchOptions?) -> PHFetchResult<PHCollectionList> {
        found(o) { t != .folder ? [] : s == .rootFolder ? [top] : s == .any || s == .regularFolder ? folders() : [] }
    }
    open class func fetchCollectionLists(withLocalIdentifiers i: [String], options o: PHFetchOptions?) -> PHFetchResult<PHCollectionList> { found(o) { (folders() + [top]).filter { i.contains($0.localIdentifier) } } }
    open class func fetchCollectionListsContaining(_ c: PHCollection, options o: PHFetchOptions?) -> PHFetchResult<PHCollectionList> { found(o) { folders().filter { $0.all().contains(c) } } }
    open class func transientCollectionList(with c: [PHCollection], title: String?) -> PHCollectionList { PassingList(c, title) }
    open class func transientCollectionList(withCollectionsFetchResult r: PHFetchResult<PHCollection>, title: String?) -> PHCollectionList { PassingList(r.items, title) }
}
private final class PassingList: PHCollectionList, @unchecked Sendable {
    private let some: [PHCollection]
    init(_ c: [PHCollection], _ t: String?) { some = c; super.init(.folder, .regularFolder, t, UUID().uuidString) }
    override func all() -> [PHCollection] { some }
}

open class PHCollectionListChangeRequest: PHChangeRequest, @unchecked Sendable {
    private let id: String
    open var title: String { didSet { let (id, t) = (id, title); Batch.add { n in guard let k = n.folders?.firstIndex(where: { $0.id == id }) else { throw PHPhotosError(.identifierNotFound) }; n.folders![k].title = t } } }
    required public init(_folder i: String, _ t: String) { (id, title) = (i, t) }
    open class func creationRequestForCollectionList(withTitle t: String) -> Self {
        let id = UUID().uuidString + "/L0/020"
        Batch.add { $0.folders = ($0.folders ?? []) + [Notes.Folder(id: id, title: t, kids: [])] }
        return Self(_folder: id, t)
    }
    public convenience init?(for l: PHCollectionList) { guard l.collectionListType == .folder else { return nil }; self.init(_folder: l.localIdentifier, l.localizedTitle ?? "") }
    public convenience init?(for l: PHCollectionList, childCollections: PHFetchResult<PHCollection>) { self.init(for: l) }
    public convenience init?(forTopLevelCollectionListUserCollections: PHFetchResult<PHCollection>) { self.init(_folder: Notes.top, "") }
    public convenience init?(forCollectionList l: PHCollectionList) { self.init(for: l) }
    public convenience init?(forCollectionList l: PHCollectionList, childCollections: PHFetchResult<PHCollection>) { self.init(for: l) }
    open var placeholderForCreatedCollectionList: PHObjectPlaceholder { PHObjectPlaceholder(id) }
    open class func deleteCollectionLists(_ l: any NSFastEnumeration) { let ids = objects(l).map(\.localIdentifier); Batch.add { for i in ids { $0.drop(i) } } }

    /// Those that are made in the same change have only their place.
    private func change(_ c: (any NSFastEnumeration)?, _ f: @escaping (inout [String], [String]) -> Void) {
        let id = id, ids = c.map(Self.objects)?.map(\.localIdentifier) ?? []
        Batch.add { n in
            var all = n.kids(id)
            f(&all, ids)
            try n.put(all, in: id)
        }
    }
    open func addChildCollections(_ c: any NSFastEnumeration) { change(c) { all, new in all += new.filter { !all.contains($0) } } }
    open func insertChildCollections(_ c: any NSFastEnumeration, at i: IndexSet) { change(c) { all, new in all.removeAll(where: new.contains); for (k, n) in zip(i, new) { all.insert(n, at: min(k, all.count)) } } }
    open func removeChildCollections(_ c: any NSFastEnumeration) { change(c) { all, old in all.removeAll(where: old.contains) } }
    open func removeChildCollections(at i: IndexSet) { change(nil) { all, _ in for k in i.reversed() where all.indices.contains(k) { all.remove(at: k) } } }
    open func replaceChildCollections(at i: IndexSet, withChildCollections c: any NSFastEnumeration) { change(c) { all, new in for (k, n) in zip(i, new) where all.indices.contains(k) { all[k] = n } } }
    open func moveChildCollections(at i: IndexSet, to: Int) { change(nil) { all, _ in let some = i.filter(all.indices.contains).map { all[$0] }; all.removeAll(where: some.contains); all.insert(contentsOf: some, at: min(to, all.count)) } }
}
