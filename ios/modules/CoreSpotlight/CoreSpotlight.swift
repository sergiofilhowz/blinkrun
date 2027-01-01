import Foundation
@_exported import UniformTypeIdentifiers

// What an app puts where the phone is searched. It is kept while the app runs, and found again by its own queries.

public let CSSearchableItemActionType = "com.apple.corespotlightitem", CSSearchableItemActivityIdentifier = "kCSSearchableItemActivityIdentifier", CSQueryContinuationActionType = "com.apple.corespotlightquery", CSSearchQueryString = "kCSSearchQueryString"
public let CSIndexErrorDomain = "CSIndexErrorDomain", CSSearchQueryErrorDomain = "CSSearchQueryErrorDomain"
public struct CSIndexError: _BridgedStoredNSError, @unchecked Sendable { public let _nsError: NSError; public init(_nsError e: NSError) { _nsError = e }; @_foreign("CSIndexError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CSIndexError; case unknownError = -1, indexUnavailableError = -1000, invalidItemError = -1001, invalidClientStateError = -1002, remoteConnectionError = -1003, quotaExceeded = -1004, indexingUnsupported = -1005, mismatchedClientState = -1006 }; public static var errorDomain: String { CSIndexErrorDomain } }
open class CSSearchableItemAttributeSet: NSObject, NSCopying, @unchecked Sendable {
    public init(itemContentType t: String) { contentType = t }
    public init(contentType t: UTType) { contentType = t.identifier }
    open var contentType: String?, title: String?, displayName: String?, contentDescription: String?, keywords: [String]?, thumbnailData: Data?, thumbnailURL: URL?, darkThumbnailURL: URL?, identifier: String?, relatedUniqueIdentifier: String?, domainIdentifier: String?, weakRelatedUniqueIdentifier: String?, contentURL: URL?, url: URL?, path: String?, alternateNames: [String]?, textContent: String?, htmlContentData: Data?, creator: String?, kind: String?, theme: String?, headline: String?, instructions: String?
    open var contentCreationDate: Date?, contentModificationDate: Date?, addedDate: Date?, lastUsedDate: Date?, metadataModificationDate: Date?, dueDate: Date?, completionDate: Date?, startDate: Date?, endDate: Date?, downloadedDate: Date?, recordingDate: Date?, rating: NSNumber?, rankingHint: NSNumber?, duration: NSNumber?, latitude: NSNumber?, longitude: NSNumber?, supportsPhoneCall: NSNumber?, supportsNavigation: NSNumber?, userCreated: NSNumber?, userOwned: NSNumber?, userCurated: NSNumber?, pageCount: NSNumber?, fileSize: NSNumber?
    open var authorNames: [String]?, authors: [Any]?, artist: String?, album: String?, genre: String?, performers: [String]?, projects: [String]?, languages: [String]?, phoneNumbers: [String]?, emailAddresses: [String]?, city: String?, country: String?, stateOrProvince: String?, namedLocation: String?, fullyFormattedAddress: String?, account: String?, comment: String?, subject: String?, organizations: [String]?, editors: [String]?, containerTitle: String?, containerDisplayName: String?, containerIdentifier: String?
    private var others: [String: any NSSecureCoding] = [:]
    open func setValue(_ v: (any NSSecureCoding)?, forCustomKey k: CSCustomAttributeKey) { others[k.keyName] = v }
    open func value(forCustomKey k: CSCustomAttributeKey) -> (any NSSecureCoding)? { others[k.keyName] }
    open func copy(with: NSZone? = nil) -> Any { self }
    var words: String { ([title, displayName, contentDescription, textContent, headline].compactMap { $0 } + (keywords ?? []) + (alternateNames ?? [])).joined(separator: " ") }
}
public final class CSCustomAttributeKey: NSObject, @unchecked Sendable { public let keyName: String, isSearchable: Bool, isSearchableByDefault: Bool, isUnique: Bool, isMultiValued: Bool; public init?(keyName k: String, searchable: Bool = true, searchableByDefault: Bool = false, unique: Bool = false, multiValued: Bool = false) { guard !k.isEmpty else { return nil }; (keyName, isSearchable, isSearchableByDefault, isUnique, isMultiValued) = (k, searchable, searchableByDefault, unique, multiValued) } }
open class CSSearchableItem: NSObject, @unchecked Sendable {
    public init(uniqueIdentifier i: String?, domainIdentifier d: String?, attributeSet: CSSearchableItemAttributeSet) { (uniqueIdentifier, domainIdentifier, self.attributeSet) = (i ?? UUID().uuidString, d, attributeSet) }
    open var uniqueIdentifier: String, domainIdentifier: String?, expirationDate: Date! = Date(timeIntervalSinceNow: 30 * 86400), attributeSet: CSSearchableItemAttributeSet, isUpdate = false
}
@objc public protocol CSSearchableIndexDelegate: NSObjectProtocol { func searchableIndex(_ i: CSSearchableIndex, reindexAllSearchableItemsWithAcknowledgementHandler: @escaping () -> Void); func searchableIndex(_ i: CSSearchableIndex, reindexSearchableItemsWithIdentifiers: [String], acknowledgementHandler: @escaping () -> Void) }
open class CSSearchableIndex: NSObject, @unchecked Sendable {
    private static let one = CSSearchableIndex(name: "default"), lock = NSLock()
    nonisolated(unsafe) private static var kept: [String: [String: CSSearchableItem]] = [:]
    open class func `default`() -> CSSearchableIndex { one }
    open class func isIndexingAvailable() -> Bool { true }
    private let name: String
    public init(name n: String) { name = n }
    public convenience init(name n: String, protectionClass: FileProtectionType?) { self.init(name: n) }
    open weak var indexDelegate: (any CSSearchableIndexDelegate)?
    static var all: [CSSearchableItem] { lock.withLock { kept.values.flatMap(\.values) } }
    private func change(_ f: (inout [String: CSSearchableItem]) -> Void, _ done: (((any Error)?) -> Void)?) { Self.lock.withLock { f(&Self.kept[name, default: [:]]) }; if let done { DispatchQueue.global().async { done(nil) } } }
    open func indexSearchableItems(_ i: [CSSearchableItem], completionHandler f: (((any Error)?) -> Void)? = nil) { change({ for one in i { $0[one.uniqueIdentifier] = one } }, f) }
    open func indexSearchableItems(_ i: [CSSearchableItem]) async throws { change({ for one in i { $0[one.uniqueIdentifier] = one } }, nil) }
    open func deleteSearchableItems(withIdentifiers i: [String], completionHandler f: (((any Error)?) -> Void)? = nil) { change({ for one in i { $0[one] = nil } }, f) }
    open func deleteSearchableItems(withIdentifiers i: [String]) async throws { change({ for one in i { $0[one] = nil } }, nil) }
    private static func isIn(_ d: String?, _ all: [String]) -> Bool { guard let d else { return false }; return all.contains { d == $0 || d.hasPrefix($0 + ".") } }
    open func deleteSearchableItems(withDomainIdentifiers i: [String], completionHandler f: (((any Error)?) -> Void)? = nil) { change({ $0 = $0.filter { !Self.isIn($0.value.domainIdentifier, i) } }, f) }
    open func deleteSearchableItems(withDomainIdentifiers i: [String]) async throws { change({ $0 = $0.filter { !Self.isIn($0.value.domainIdentifier, i) } }, nil) }
    open func deleteAllSearchableItems(completionHandler f: (((any Error)?) -> Void)? = nil) { change({ $0 = [:] }, f) }
    open func deleteAllSearchableItems() async throws { change({ $0 = [:] }, nil) }
    private var state: Data?
    open func beginBatch() {}
    open func endBatch(withClientState s: Data, completionHandler f: (((any Error)?) -> Void)? = nil) { state = s; f?(nil) }
    open func endBatch(withClientState s: Data) async throws { state = s }
    open func fetchLastClientState(completionHandler f: @escaping (Data?, (any Error)?) -> Void) { f(state, nil) }
    open func fetchLastClientState() async throws -> Data { state ?? Data() }
}
open class CSSearchQueryContext: NSObject, @unchecked Sendable { public override init() {}; open var fetchAttributes: [String] = [], filterQueries: [String] = [], keyboardLanguage: String? }
/// Of the language of queries it knows `attribute == "words*"cd`: whatever stands in quotes is looked for in an item's words.
open class CSSearchQuery: NSObject, @unchecked Sendable {
    private let wanted: [String]
    public init(queryString q: String, queryContext: CSSearchQueryContext?) { wanted = q.split(separator: "\"", omittingEmptySubsequences: false).enumerated().filter { $0.offset % 2 == 1 }.map { $0.element.trimmingCharacters(in: ["*"]) } }
    public convenience init(queryString q: String, attributes: [String]?) { self.init(queryString: q, queryContext: nil) }
    open var foundItemsHandler: (([CSSearchableItem]) -> Void)?, completionHandler: (((any Error)?) -> Void)?
    open private(set) var isCancelled = false, foundItemCount = 0
    private var hits: [CSSearchableItem] { CSSearchableIndex.all.filter { i in let w = i.attributeSet.words; return wanted.contains { w.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil } } }
    open func start() { let h = hits; foundItemCount = h.count; DispatchQueue.global().async { guard !self.isCancelled else { return }; if !h.isEmpty { self.foundItemsHandler?(h) }; self.completionHandler?(nil) } }
    open func cancel() { isCancelled = true }
    public struct Item: Sendable { public let item: CSSearchableItem }
    public var results: AsyncThrowingStream<Item, any Error> { AsyncThrowingStream { c in for h in hits { c.yield(Item(item: h)) }; c.finish() } }
}
