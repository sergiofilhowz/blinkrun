// Where an app's things are kept to be found. It is there while the app runs: the next time it has to be filled again, and so says what an
// app last wrote of its state.

/// A guess
public let CoreSpotlightAPIVersion: Int32 = 40
public let CSIndexErrorDomain = "CSIndexErrorDomain", CSSearchQueryErrorDomain = "CSSearchQueryErrorDomain"
public struct CSIndexError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("CSIndexError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CSIndexError; case unknownError = -1, indexUnavailableError = -1000, invalidItemError = -1001, invalidClientStateError = -1002, remoteConnectionError = -1003, quotaExceeded = -1004, indexingUnsupported = -1005, mismatchedClientState = -1006 }
    public static var errorDomain: String { CSIndexErrorDomain }
    public static let unknownError = Code.unknownError, indexUnavailableError = Code.indexUnavailableError, invalidItemError = Code.invalidItemError, invalidClientStateError = Code.invalidClientStateError, remoteConnectionError = Code.remoteConnectionError, quotaExceeded = Code.quotaExceeded, indexingUnsupported = Code.indexingUnsupported, mismatchedClientState = Code.mismatchedClientState
}
public struct CSSearchQueryError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("CSSearchQueryErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CSSearchQueryError; case unknown = -2000, indexUnreachable = -2001, invalidQuery = -2002, cancelled = -2003 }
    public static var errorDomain: String { CSSearchQueryErrorDomain }
    public static let unknown = Code.unknown, indexUnreachable = Code.indexUnreachable, invalidQuery = Code.invalidQuery, cancelled = Code.cancelled
}

@objc public protocol CSSearchableIndexDelegate: NSObjectProtocol {
    func searchableIndex(_ i: CSSearchableIndex, reindexAllSearchableItemsWithAcknowledgementHandler: @escaping () -> Void)
    func searchableIndex(_ i: CSSearchableIndex, reindexSearchableItemsWithIdentifiers: [String], acknowledgementHandler: @escaping () -> Void)
    @objc optional func searchableIndexDidThrottle(_ i: CSSearchableIndex)
    @objc optional func searchableIndexDidFinishThrottle(_ i: CSSearchableIndex)
    @objc optional func data(for i: CSSearchableIndex, itemIdentifier: String, typeIdentifier: String) throws -> Data
    @objc optional func fileURL(for i: CSSearchableIndex, itemIdentifier: String, typeIdentifier: String, inPlace: Bool) throws -> URL
    @objc optional func searchableItemsDidUpdate(_ i: [CSSearchableItem])
    @objc optional func searchableItems(forIdentifiers i: [String], searchableItemsHandler: @escaping @Sendable ([CSSearchableItem]) -> Void)
    @objc optional func searchableItems(forIdentifiers i: [String], protectionClass: FileProtectionType, searchableItemsHandler: @escaping @Sendable ([CSSearchableItem]) -> Void)
}
open class CSSearchableIndex: NSObject, @unchecked Sendable {
    private struct Shelf { var items: [String: CSSearchableItem] = [:], state: Data?, guarded: FileProtectionType? }
    private typealias Change = (inout [String: CSSearchableItem]) -> Void
    private static let one = CSSearchableIndex(name: "default"), lock = NSLock()
    nonisolated(unsafe) private static var kept: [String: Shelf] = [:]
    open class func `default`() -> CSSearchableIndex { one }
    open class func isIndexingAvailable() -> Bool { true }
    private let name: String
    public let protectionClass: FileProtectionType
    public convenience init(name n: String) { self.init(name: n, protectionClass: nil) }
    public init(name n: String, protectionClass c: FileProtectionType?) { (name, protectionClass) = (n, c ?? .completeUntilFirstUserAuthentication); super.init(); Self.lock.withLock { Self.kept[n, default: Shelf()].guarded = c ?? Self.kept[n]?.guarded } }
    open weak var indexDelegate: (any CSSearchableIndexDelegate)?
    /// All that isn't too old, in the indexes that somebody asks for
    static func all(_ guarded: [FileProtectionType]) -> [CSSearchableItem] {
        let now = Date()
        return lock.withLock { kept.values.filter { guarded.isEmpty || guarded.contains($0.guarded ?? .completeUntilFirstUserAuthentication) }.flatMap(\.items.values) }.filter { $0.expirationDate.map { $0 > now } ?? true }
    }

    /// Between the beginning and the end of a batch nothing is changed yet.
    private var batch: [Change]?
    private func change(_ f: @escaping Change) { Self.lock.withLock { if batch != nil { batch!.append(f) } else { f(&Self.kept[name, default: Shelf()].items) } } }
    private func tells(_ f: (((any Error)?) -> Void)?, _ c: CSIndexError.Code? = nil) { if let f { DispatchQueue.global().async { f(c.map { CSIndexError($0) }) } } }
    private func add(_ all: [CSSearchableItem]) {
        let all = all.map { $0.copied() }
        change { kept in for i in all { if !i.isUpdate { kept[i.uniqueIdentifier] = i } else if let old = kept[i.uniqueIdentifier] { let new = old.copied(); new.attributeSet.update(i.attributeSet); new.domainIdentifier = i.domainIdentifier ?? old.domainIdentifier; new.expirationDate = i.expirationDate; kept[i.uniqueIdentifier] = new } } }
    }
    private func drop(_ i: [String]) { change { for one in i { $0[one] = nil } } }
    private func drop(in all: [String]) { change { $0 = $0.filter { one in !all.contains { let d = one.value.domainIdentifier; return d == $0 || d?.hasPrefix($0 + ".") == true } } } }
    open func indexSearchableItems(_ i: [CSSearchableItem], completionHandler f: (((any Error)?) -> Void)? = nil) { add(i); tells(f) }
    open func indexSearchableItems(_ i: [CSSearchableItem]) async throws { add(i) }
    open func deleteSearchableItems(withIdentifiers i: [String], completionHandler f: (((any Error)?) -> Void)? = nil) { drop(i); tells(f) }
    open func deleteSearchableItems(withIdentifiers i: [String]) async throws { drop(i) }
    open func deleteSearchableItems(withDomainIdentifiers i: [String], completionHandler f: (((any Error)?) -> Void)? = nil) { drop(in: i); tells(f) }
    open func deleteSearchableItems(withDomainIdentifiers i: [String]) async throws { drop(in: i) }
    open func deleteAllSearchableItems(completionHandler f: (((any Error)?) -> Void)? = nil) { change { $0 = [:] }; tells(f) }
    open func deleteAllSearchableItems() async throws { change { $0 = [:] } }

    open func beginBatch() { Self.lock.withLock { batch = [] } }
    /// The state goes in together with what was changed, or neither does.
    private func ends(_ s: Data, _ expected: Data??) -> CSIndexError.Code? {
        Self.lock.withLock {
            let all = batch ?? []
            batch = nil
            if s.count > 250 { return .invalidClientStateError }
            if let expected, expected != Self.kept[name]?.state { return .mismatchedClientState }
            for f in all { f(&Self.kept[name, default: Shelf()].items) }
            Self.kept[name, default: Shelf()].state = s
            return nil
        }
    }
    open func endBatch(withClientState s: Data, completionHandler f: (((any Error)?) -> Void)? = nil) { tells(f, ends(s, nil)) }
    open func endBatch(withClientState s: Data) async throws { if let c = ends(s, nil) { throw CSIndexError(c) } }
    open func endIndexBatch(expectedClientState e: Data?, newClientState s: Data, completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { tells(f, ends(s, .some(e))) }
    open func endIndexBatch(expectedClientState e: Data?, newClientState s: Data) async throws { if let c = ends(s, .some(e)) { throw CSIndexError(c) } }
    private var state: Data? { Self.lock.withLock { Self.kept[name]?.state } }
    open func fetchLastClientState(completionHandler f: @escaping (Data?, (any Error)?) -> Void) { let s = state; DispatchQueue.global().async { f(s, nil) } }
    open func fetchLastClientState() async throws -> Data { state ?? Data() }
    /// What is behind a thing that was found: its app gives that. Another app's needs a right that Apple gives.
    open func fetchData(forBundleIdentifier b: String, itemIdentifier i: String, contentType t: UTType, completionHandler f: @escaping @Sendable (Data?, (any Error)?) -> Void) {
        do { let d = try fetched(b, i, t); DispatchQueue.global().async { f(d, nil) } } catch { DispatchQueue.global().async { f(nil, error) } }
    }
    open func fetchData(forBundleIdentifier b: String, itemIdentifier i: String, contentType t: UTType) async throws -> Data { try fetched(b, i, t) }
    private func fetched(_ b: String, _ i: String, _ t: UTType) throws -> Data {
        guard b == Bundle.main.bundleIdentifier, let d = try indexDelegate?.data?(for: self, itemIdentifier: i, typeIdentifier: t.identifier) else { throw CSIndexError(.indexUnavailableError) }
        return d
    }
}
/// What an extension is that fills the index while its app is gone. It is never gone here without its index.
open class CSIndexExtensionRequestHandler: NSObject, CSSearchableIndexDelegate, NSExtensionRequestHandling {
    public override init() { super.init() }
    open func beginRequest(with context: NSExtensionContext) { unready("an extension that fills the index, which nobody runs here") }
    open func searchableIndex(_ i: CSSearchableIndex, reindexAllSearchableItemsWithAcknowledgementHandler f: @escaping () -> Void) { f() }
    open func searchableIndex(_ i: CSSearchableIndex, reindexSearchableItemsWithIdentifiers: [String], acknowledgementHandler f: @escaping () -> Void) { f() }
}
/// What an extension is that reads files for the search of the whole phone
open class CSImportExtension: NSObject, NSExtensionRequestHandling { public override init() { super.init() }; open func beginRequest(with context: NSExtensionContext) { unready("an extension that reads files for the search of the phone, which nobody runs here") }; open func update(_ attributes: CSSearchableItemAttributeSet, forFileAt: URL) throws {} }
open class CSSearchableIndexDescription: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let protectionClass: FileProtectionType?
    private override init() { protectionClass = nil }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(protectionClass?.rawValue, forKey: "protectionClass") }
    public required init?(coder c: NSCoder) { protectionClass = (c.decodeObject(of: NSString.self, forKey: "protectionClass") as String?).map { FileProtectionType(rawValue: $0) } }
    public func copy(with: NSZone? = nil) -> Any { self }
}
