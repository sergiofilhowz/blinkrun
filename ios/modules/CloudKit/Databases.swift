// The way to iCloud, which ends at once: nobody is signed in, as on a simulator without an account. What is a person's own can't be had
// without one. What is public could be read by anybody, but only from Apple's servers.

extension NSNotification.Name { public static let CKAccountChanged = NSNotification.Name("CKAccountChangedNotification") }
@_foreign public enum CKAccountStatus: Int, Sendable { case couldNotDetermine, available, restricted, noAccount, temporarilyUnavailable }

open class CKContainer: NSObject, @unchecked Sendable {
    @_foreign("CKApplicationPermissions") public struct ApplicationPermissions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let userDiscoverability = Self(rawValue: 1) }
    @_foreign("CKApplicationPermissionStatus") public enum ApplicationPermissionStatus: Int, Sendable { case initialState, couldNotComplete, denied, granted }
    public let containerIdentifier: String?
    private static let own = CKContainer(identifier: "iCloud." + (Bundle.main.bundleIdentifier ?? ""))
    public init(identifier: String) { containerIdentifier = identifier }
    open class func `default`() -> CKContainer { own }
    public let privateCloudDatabase = CKDatabase(.private), publicCloudDatabase = CKDatabase(.public), sharedCloudDatabase = CKDatabase(.shared)
    open func database(with s: CKDatabase.Scope) -> CKDatabase { s == .public ? publicCloudDatabase : s == .private ? privateCloudDatabase : sharedCloudDatabase }
    open func add(_ o: CKOperation) { CKDatabase.line.addOperation(o) }

    open func accountStatus(completionHandler f: @escaping @Sendable (CKAccountStatus, (any Error)?) -> Void) { DispatchQueue.global().async { f(.noAccount, nil) } }
    open func accountStatus() async throws -> CKAccountStatus { await Task.yield(); return .noAccount }
    fileprivate func none<T>(_ f: @escaping @Sendable (T?, (any Error)?) -> Void) { DispatchQueue.global().async { f(nil, CKError.signedOut) } }
    open func fetchUserRecordID(completionHandler f: @escaping @Sendable (CKRecord.ID?, (any Error)?) -> Void) { none(f) }
    open func userRecordID() async throws -> CKRecord.ID { await Task.yield(); throw CKError.signedOut }
    open func requestApplicationPermission(_ p: ApplicationPermissions, completionHandler f: @escaping @Sendable (ApplicationPermissionStatus, (any Error)?) -> Void) { DispatchQueue.global().async { f(.couldNotComplete, CKError.signedOut) } }
    open func requestApplicationPermission(_ p: ApplicationPermissions) async throws -> ApplicationPermissionStatus { await Task.yield(); throw CKError.signedOut }
    open func status(forApplicationPermission p: ApplicationPermissions, completionHandler f: @escaping @Sendable (ApplicationPermissionStatus, (any Error)?) -> Void) { requestApplicationPermission(p, completionHandler: f) }
    open func status(forApplicationPermission p: ApplicationPermissions) async throws -> ApplicationPermissionStatus { try await requestApplicationPermission(p) }
    open func fetchShareMetadata(with u: URL, completionHandler f: @escaping @Sendable (CKShare.Metadata?, (any Error)?) -> Void) { none(f) }
    open func shareMetadata(for u: URL) async throws -> CKShare.Metadata { await Task.yield(); throw CKError.signedOut }
    open func accept(_ m: CKShare.Metadata, completionHandler f: @escaping @Sendable (CKShare?, (any Error)?) -> Void) { none(f) }
    @discardableResult open func accept(_ m: CKShare.Metadata) async throws -> CKShare { await Task.yield(); throw CKError.signedOut }
}
/// Many at once, each with an answer of its own. Nobody is signed in, so there is none for any.
extension CKContainer {
    private func none<T>(_ f: @escaping @Sendable (Result<T, any Error>) -> Void) { DispatchQueue.global().async { f(.failure(CKError.signedOut)) } }
    private func no<T>() async throws -> T { await Task.yield(); throw CKError.signedOut }
    public func fetchShareParticipant(withEmailAddress: String, completionHandler f: @escaping @Sendable (CKShare.Participant?, (any Error)?) -> Void) { none(f) }
    public func fetchShareParticipant(withPhoneNumber: String, completionHandler f: @escaping @Sendable (CKShare.Participant?, (any Error)?) -> Void) { none(f) }
    public func fetchShareParticipant(withUserRecordID: CKRecord.ID, completionHandler f: @escaping @Sendable (CKShare.Participant?, (any Error)?) -> Void) { none(f) }
    public func fetchShareMetadatas(for: [URL], completionHandler f: @escaping @Sendable (Result<[URL: Result<CKShare.Metadata, any Error>], any Error>) -> Void) { none(f) }
    public func fetchShareParticipants(forEmailAddresses: [String], completionHandler f: @escaping @Sendable (Result<[String: Result<CKShare.Participant, any Error>], any Error>) -> Void) { none(f) }
    public func fetchShareParticipants(forPhoneNumbers: [String], completionHandler f: @escaping @Sendable (Result<[String: Result<CKShare.Participant, any Error>], any Error>) -> Void) { none(f) }
    public func fetchShareParticipants(forUserRecordIDs: [CKRecord.ID], completionHandler f: @escaping @Sendable (Result<[CKRecord.ID: Result<CKShare.Participant, any Error>], any Error>) -> Void) { none(f) }
    public func shareMetadatas(for: [URL]) async throws -> [URL: Result<CKShare.Metadata, any Error>] { try await no() }
    public func shareParticipant(forEmailAddress: String) async throws -> CKShare.Participant { try await no() }
    public func shareParticipant(forPhoneNumber: String) async throws -> CKShare.Participant { try await no() }
    public func shareParticipant(forUserRecordID: CKRecord.ID) async throws -> CKShare.Participant { try await no() }
    public func shareParticipants(for: [CKUserIdentity.LookupInfo]) async throws -> [CKUserIdentity.LookupInfo: Result<CKShare.Participant, any Error>] { try await no() }
    public func shareParticipants(forEmailAddresses: [String]) async throws -> [String: Result<CKShare.Participant, any Error>] { try await no() }
    public func shareParticipants(forPhoneNumbers: [String]) async throws -> [String: Result<CKShare.Participant, any Error>] { try await no() }
    public func shareParticipants(forUserRecordIDs: [CKRecord.ID]) async throws -> [CKRecord.ID: Result<CKShare.Participant, any Error>] { try await no() }
    public func accept(_ all: [CKShare.Metadata], completionHandler f: @escaping @Sendable (Result<[CKShare.Metadata: Result<CKShare, any Error>], any Error>) -> Void) { none(f) }
    public func accept(_ all: [CKShare.Metadata]) async throws -> [CKShare.Metadata: Result<CKShare, any Error>] { try await no() }
    public func requestShareAccess(for: [URL]) async throws -> [URL: Result<Void, any Error>] { try await no() }
    // Who of somebody's friends has the app, as it was asked before iOS 17
    public typealias ApplicationPermissionBlock = CKContainer_Application_PermissionBlock
    public enum Application { public typealias Permissions = CKContainer.ApplicationPermissions; public typealias PermissionStatus = CKContainer.ApplicationPermissionStatus; public typealias PermissionBlock = CKContainer_Application_PermissionBlock }
    public func discoverAllIdentities(completionHandler f: @escaping @Sendable ([CKUserIdentity]?, (any Error)?) -> Void) { none(f) }
    public func discoverUserIdentity(withEmailAddress: String, completionHandler f: @escaping @Sendable (CKUserIdentity?, (any Error)?) -> Void) { none(f) }
    public func discoverUserIdentity(withPhoneNumber: String, completionHandler f: @escaping @Sendable (CKUserIdentity?, (any Error)?) -> Void) { none(f) }
    public func discoverUserIdentity(withUserRecordID: CKRecord.ID, completionHandler f: @escaping @Sendable (CKUserIdentity?, (any Error)?) -> Void) { none(f) }
    public func discoverUserIdentities(forEmailAddresses: [String], completionHandler f: @escaping @Sendable (Result<[String: CKUserIdentity], any Error>) -> Void) { none(f) }
    public func discoverUserIdentities(forPhoneNumbers: [String], completionHandler f: @escaping @Sendable (Result<[String: CKUserIdentity], any Error>) -> Void) { none(f) }
    public func discoverUserIdentities(forUserRecordIDs: [CKRecord.ID], completionHandler f: @escaping @Sendable (Result<[CKRecord.ID: CKUserIdentity], any Error>) -> Void) { none(f) }
    public func allUserIdentitiesFromContacts() async throws -> [CKUserIdentity] { try await no() }
    public func userIdentities(forEmailAddresses: [String]) async throws -> [String: CKUserIdentity] { try await no() }
    public func userIdentities(forPhoneNumbers: [String]) async throws -> [String: CKUserIdentity] { try await no() }
    public func userIdentities(forUserRecordIDs: [CKRecord.ID]) async throws -> [CKRecord.ID: CKUserIdentity] { try await no() }
    public func userIdentity(forEmailAddress: String) async throws -> CKUserIdentity? { try await no() }
    public func userIdentity(forPhoneNumber: String) async throws -> CKUserIdentity? { try await no() }
    public func userIdentity(forUserRecordID: CKRecord.ID) async throws -> CKUserIdentity? { try await no() }
    // What goes on while the app is gone: nothing that needs an account was ever begun.
    public func fetchAllLongLivedOperationIDs(completionHandler f: @escaping @Sendable ([CKOperation.ID]?, (any Error)?) -> Void) { DispatchQueue.global().async { f([], nil) } }
    public func fetchLongLivedOperation(withID: CKOperation.ID, completionHandler f: @escaping @Sendable (CKOperation?, (any Error)?) -> Void) { DispatchQueue.global().async { f(nil, nil) } }
    public func allLongLivedOperationIDs() async throws -> [CKOperation.ID] { await Task.yield(); return [] }
    public func longLivedOperation(for: CKOperation.ID) async throws -> CKOperation? { await Task.yield(); return nil }
    @discardableResult public func configuredWith<R>(configuration c: CKOperation.Configuration? = nil, group g: CKOperationGroup? = nil, body: (CKContainer) throws -> R) rethrows -> R { try body(self) }
    @discardableResult public func configuredWith<R>(configuration c: CKOperation.Configuration? = nil, group g: CKOperationGroup? = nil, body: @Sendable (CKContainer) async throws -> R) async rethrows -> R { try await body(self) }
}
public typealias CKContainer_Application_PermissionBlock = @Sendable (CKContainer.ApplicationPermissionStatus, (any Error)?) -> Void
public typealias CKContainer_Application_PermissionStatus = CKContainer.ApplicationPermissionStatus
public typealias CKContainer_Application_Permissions = CKContainer.ApplicationPermissions
extension CKError {
    static var signedOut: CKError { CKError(.notAuthenticated, userInfo: [NSLocalizedDescriptionKey: "This request requires an authenticated account"]) }
    static var offline: CKError { CKError(.networkUnavailable, userInfo: [NSLocalizedDescriptionKey: "The Internet connection appears to be offline."]) }
}

open class CKDatabase: NSObject, @unchecked Sendable {
    @_foreign("CKDatabaseScope") public enum Scope: Int, Sendable { case `public` = 1, `private`, shared }
    public let databaseScope: Scope
    fileprivate static let line = OperationQueue()
    init(_ s: Scope) { databaseScope = s }
    /// Why nothing of it can be had, or be changed.
    fileprivate func why(writes: Bool) -> CKError {
        if databaseScope != .public || writes { return .signedOut }
        _asksApple("reading a public database of CloudKit")
        return .offline
    }
    private func none<T>(writes: Bool = false, _ f: @escaping @Sendable (T?, (any Error)?) -> Void) { let e = why(writes: writes); DispatchQueue.global().async { f(nil, e) } }
    private func no<T>(writes: Bool = false) async throws -> T { await Task.yield(); throw why(writes: writes) }
    open func add(_ o: CKDatabaseOperation) { o.database = self; Self.line.addOperation(o) }

    open func fetch(withRecordID i: CKRecord.ID, completionHandler f: @escaping @Sendable (CKRecord?, (any Error)?) -> Void) { none(f) }
    open func save(_ r: CKRecord, completionHandler f: @escaping @Sendable (CKRecord?, (any Error)?) -> Void) { none(writes: true, f) }
    open func delete(withRecordID i: CKRecord.ID, completionHandler f: @escaping @Sendable (CKRecord.ID?, (any Error)?) -> Void) { none(writes: true, f) }
    open func perform(_ q: CKQuery, inZoneWith z: CKRecordZone.ID?, completionHandler f: @escaping @Sendable ([CKRecord]?, (any Error)?) -> Void) { none(f) }
    open func fetch(withQuery q: CKQuery, inZoneWith z: CKRecordZone.ID? = nil, desiredKeys: [CKRecord.FieldKey]? = nil, resultsLimit: Int = 0, completionHandler f: @escaping @Sendable (Result<(matchResults: [(CKRecord.ID, Result<CKRecord, any Error>)], queryCursor: CKQueryOperation.Cursor?), any Error>) -> Void) { let e = why(writes: false); DispatchQueue.global().async { f(.failure(e)) } }
    open func fetchAllRecordZones(completionHandler f: @escaping @Sendable ([CKRecordZone]?, (any Error)?) -> Void) { none(f) }
    open func fetch(withRecordZoneID i: CKRecordZone.ID, completionHandler f: @escaping @Sendable (CKRecordZone?, (any Error)?) -> Void) { none(f) }
    open func save(_ z: CKRecordZone, completionHandler f: @escaping @Sendable (CKRecordZone?, (any Error)?) -> Void) { none(writes: true, f) }
    open func delete(withRecordZoneID i: CKRecordZone.ID, completionHandler f: @escaping @Sendable (CKRecordZone.ID?, (any Error)?) -> Void) { none(writes: true, f) }
    open func fetchAllSubscriptions(completionHandler f: @escaping @Sendable ([CKSubscription]?, (any Error)?) -> Void) { none(writes: true, f) }
    open func fetch(withSubscriptionID i: CKSubscription.ID, completionHandler f: @escaping @Sendable (CKSubscription?, (any Error)?) -> Void) { none(writes: true, f) }
    open func save(_ s: CKSubscription, completionHandler f: @escaping @Sendable (CKSubscription?, (any Error)?) -> Void) { none(writes: true, f) }
    open func delete(withSubscriptionID i: CKSubscription.ID, completionHandler f: @escaping @Sendable (String?, (any Error)?) -> Void) { none(writes: true, f) }

    open func record(for i: CKRecord.ID) async throws -> CKRecord { try await no() }
    @discardableResult open func save(_ r: CKRecord) async throws -> CKRecord { try await no(writes: true) }
    @discardableResult open func deleteRecord(withID i: CKRecord.ID) async throws -> CKRecord.ID { try await no(writes: true) }
    open func records(for all: [CKRecord.ID], desiredKeys: [CKRecord.FieldKey]? = nil) async throws -> [CKRecord.ID: Result<CKRecord, any Error>] { try await no() }
    open func records(matching q: CKQuery, inZoneWith z: CKRecordZone.ID? = nil, desiredKeys: [CKRecord.FieldKey]? = nil, resultsLimit: Int = 0) async throws -> (matchResults: [(CKRecord.ID, Result<CKRecord, any Error>)], queryCursor: CKQueryOperation.Cursor?) { try await no() }
    open func records(continuingMatchFrom c: CKQueryOperation.Cursor, desiredKeys: [CKRecord.FieldKey]? = nil, resultsLimit: Int = 0) async throws -> (matchResults: [(CKRecord.ID, Result<CKRecord, any Error>)], queryCursor: CKQueryOperation.Cursor?) { try await no() }
    @discardableResult open func modifyRecords(saving: [CKRecord], deleting: [CKRecord.ID], savePolicy: CKModifyRecordsOperation.RecordSavePolicy = .ifServerRecordUnchanged, atomically: Bool = true) async throws -> (saveResults: [CKRecord.ID: Result<CKRecord, any Error>], deleteResults: [CKRecord.ID: Result<Void, any Error>]) { try await no(writes: true) }
    open func allRecordZones() async throws -> [CKRecordZone] { try await no() }
    open func recordZone(for i: CKRecordZone.ID) async throws -> CKRecordZone { try await no() }
    @discardableResult open func save(_ z: CKRecordZone) async throws -> CKRecordZone { try await no(writes: true) }
    @discardableResult open func deleteRecordZone(withID i: CKRecordZone.ID) async throws -> CKRecordZone.ID { try await no(writes: true) }
    @discardableResult open func modifyRecordZones(saving: [CKRecordZone], deleting: [CKRecordZone.ID]) async throws -> (saveResults: [CKRecordZone.ID: Result<CKRecordZone, any Error>], deleteResults: [CKRecordZone.ID: Result<Void, any Error>]) { try await no(writes: true) }
    open func allSubscriptions() async throws -> [CKSubscription] { try await no(writes: true) }
    open func subscription(for i: CKSubscription.ID) async throws -> CKSubscription { try await no(writes: true) }
    @discardableResult open func save(_ s: CKSubscription) async throws -> CKSubscription { try await no(writes: true) }
    @discardableResult open func deleteSubscription(withID i: CKSubscription.ID) async throws -> CKSubscription.ID { try await no(writes: true) }
    public typealias Found = (matchResults: [(CKRecord.ID, Result<CKRecord, any Error>)], queryCursor: CKQueryOperation.Cursor?)
    private func none<T>(writes: Bool = false, _ f: @escaping @Sendable (Result<T, any Error>) -> Void) { let e = why(writes: writes); DispatchQueue.global().async { f(.failure(e)) } }
    open func fetch(withRecordIDs: [CKRecord.ID], desiredKeys: [CKRecord.FieldKey]? = nil, completionHandler f: @escaping @Sendable (Result<[CKRecord.ID: Result<CKRecord, any Error>], any Error>) -> Void) { none(f) }
    open func fetch(withCursor: CKQueryOperation.Cursor, desiredKeys: [CKRecord.FieldKey]? = nil, resultsLimit: Int = CKQueryOperation.maximumResults, completionHandler f: @escaping @Sendable (Result<Found, any Error>) -> Void) { none(f) }
    open func modifyRecords(saving: [CKRecord], deleting: [CKRecord.ID], savePolicy: CKModifyRecordsOperation.RecordSavePolicy = .ifServerRecordUnchanged, atomically: Bool = true, completionHandler f: @escaping @Sendable (Result<(saveResults: [CKRecord.ID: Result<CKRecord, any Error>], deleteResults: [CKRecord.ID: Result<Void, any Error>]), any Error>) -> Void) { none(writes: true, f) }
    open func recordZones(for: [CKRecordZone.ID]) async throws -> [CKRecordZone.ID: Result<CKRecordZone, any Error>] { try await no() }
    open func fetch(withRecordZoneIDs: [CKRecordZone.ID], completionHandler f: @escaping @Sendable (Result<[CKRecordZone.ID: Result<CKRecordZone, any Error>], any Error>) -> Void) { none(f) }
    open func modifyRecordZones(saving: [CKRecordZone], deleting: [CKRecordZone.ID], completionHandler f: @escaping @Sendable (Result<(saveResults: [CKRecordZone.ID: Result<CKRecordZone, any Error>], deleteResults: [CKRecordZone.ID: Result<Void, any Error>]), any Error>) -> Void) { none(writes: true, f) }
    open func subscriptions(for: [CKSubscription.ID]) async throws -> [CKSubscription.ID: Result<CKSubscription, any Error>] { try await no(writes: true) }
    open func fetch(withSubscriptionIDs: [CKSubscription.ID], completionHandler f: @escaping @Sendable (Result<[CKSubscription.ID: Result<CKSubscription, any Error>], any Error>) -> Void) { none(writes: true, f) }
    @discardableResult open func modifySubscriptions(saving: [CKSubscription], deleting: [CKSubscription.ID]) async throws -> (saveResults: [CKSubscription.ID: Result<CKSubscription, any Error>], deleteResults: [CKSubscription.ID: Result<Void, any Error>]) { try await no(writes: true) }
    open func modifySubscriptions(saving: [CKSubscription], deleting: [CKSubscription.ID], completionHandler f: @escaping @Sendable (Result<(saveResults: [CKSubscription.ID: Result<CKSubscription, any Error>], deleteResults: [CKSubscription.ID: Result<Void, any Error>]), any Error>) -> Void) { none(writes: true, f) }
    open func fetchDatabaseChanges(since: CKServerChangeToken?, resultsLimit: Int? = nil, completionHandler f: @escaping @Sendable (Result<(modifications: [DatabaseChange.Modification], deletions: [DatabaseChange.Deletion], changeToken: CKServerChangeToken, moreComing: Bool), any Error>) -> Void) { none(f) }
    open func fetchRecordZoneChanges(inZoneWith: CKRecordZone.ID, since: CKServerChangeToken?, desiredKeys: [CKRecord.FieldKey]? = nil, resultsLimit: Int? = nil, completionHandler f: @escaping @Sendable (Result<(modificationResultsByID: [CKRecord.ID: Result<RecordZoneChange.Modification, any Error>], deletions: [RecordZoneChange.Deletion], changeToken: CKServerChangeToken, moreComing: Bool), any Error>) -> Void) { none(f) }
    @discardableResult open func configuredWith<R>(configuration c: CKOperation.Configuration? = nil, group g: CKOperationGroup? = nil, body: (CKDatabase) throws -> R) rethrows -> R { try body(self) }
    @discardableResult open func configuredWith<R>(configuration c: CKOperation.Configuration? = nil, group g: CKOperationGroup? = nil, body: @Sendable (CKDatabase) async throws -> R) async rethrows -> R { try await body(self) }
    open func databaseChanges(since t: CKServerChangeToken?, resultsLimit: Int? = nil) async throws -> (modifications: [DatabaseChange.Modification], deletions: [DatabaseChange.Deletion], changeToken: CKServerChangeToken, moreComing: Bool) { try await no() }
    open func recordZoneChanges(inZoneWith z: CKRecordZone.ID, since t: CKServerChangeToken?, desiredKeys: [CKRecord.FieldKey]? = nil, resultsLimit: Int? = nil) async throws -> (modificationResultsByID: [CKRecord.ID: Result<RecordZoneChange.Modification, any Error>], deletions: [RecordZoneChange.Deletion], changeToken: CKServerChangeToken, moreComing: Bool) { try await no() }
    public enum DatabaseChange { public struct Modification: Hashable, Sendable { public let zoneID: CKRecordZone.ID }; public struct Deletion: Hashable, Sendable { public enum Reason: Sendable { case deleted, purged, encryptedDataReset }; public let zoneID: CKRecordZone.ID, reason: Reason } }
    public enum RecordZoneChange { public struct Modification: Hashable, @unchecked Sendable { public let record: CKRecord }; public struct Deletion: Hashable, Sendable { public let recordID: CKRecord.ID, recordType: CKRecord.RecordType } }
}

// MARK: Operations

/// Each says to everybody who waits for it what a database would have said.
open class CKOperation: Operation, @unchecked Sendable {
    public typealias ID = String
    static func newID() -> String { let n = String(UInt64.random(in: 0 ... .max), radix: 16, uppercase: true); return String(repeating: "0", count: 16 - n.count) + n }
    open class Configuration: NSObject, @unchecked Sendable { open var container: CKContainer?, qualityOfService = QualityOfService.default, allowsCellularAccess = true, isLongLived = false, timeoutIntervalForRequest: TimeInterval = 60, timeoutIntervalForResource: TimeInterval = 604_800; public override init() { super.init() }
        fileprivate init(like c: Configuration) {
            super.init()
            (container, qualityOfService, allowsCellularAccess, isLongLived) = (c.container, c.qualityOfService, c.allowsCellularAccess, c.isLongLived)
            (timeoutIntervalForRequest, timeoutIntervalForResource) = (c.timeoutIntervalForRequest, c.timeoutIntervalForResource)
        }
        fileprivate final var own: String { "timeoutForRequest=\(NSNumber(value: timeoutIntervalForRequest)), discretionary=Infers Disc" }
        open override var description: String { _said("CKOperationConfiguration", own) }
    }
    open var configuration: Configuration! = Configuration(), group: CKOperationGroup?, longLivedOperationWasPersistedBlock: (() -> Void)?
    public let operationID: ID = newID()
    open override var description: String {
        let first: String = switch queuePriority { case .veryLow: "Very Low"; case .low: "Low"; case .high: "High"; case .veryHigh: "Very High"; default: "Normal (default)" }
        let how: String = switch qualityOfService { case .userInteractive: "User Interactive"; case .userInitiated: "User Initiated"; case .utility: "Utility"; case .background: "Background"; default: "Default (default)" }
        return _said("\(NSStringFromClass(type(of: self)))", "queuePriority=\(first), operationID=\(operationID), resolvedConfig={ \(configuration.own) }, qos=\(how)")
    }
    open override var debugDescription: String {
        func yes(_ b: Bool) -> String { b ? "YES" : "NO" }
        return "<\(NSStringFromClass(type(of: self))) 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16)) isFinished=\(yes(isFinished)) isReady=\(yes(isReady)) isCancelled=\(yes(isCancelled)) isExecuting=\(yes(isExecuting))>"
    }
    // What a configuration says now, as it was said to the operation itself before
    open var allowsCellularAccess: Bool { get { configuration.allowsCellularAccess } set { configuration.allowsCellularAccess = newValue } }
    open var container: CKContainer? { get { configuration.container } set { configuration.container = newValue } }
    open var isLongLived: Bool { get { configuration.isLongLived } set { configuration.isLongLived = newValue } }
    open var timeoutIntervalForRequest: TimeInterval { get { configuration.timeoutIntervalForRequest } set { configuration.timeoutIntervalForRequest = newValue } }
    open var timeoutIntervalForResource: TimeInterval { get { configuration.timeoutIntervalForResource } set { configuration.timeoutIntervalForResource = newValue } }
    public override init() { super.init() }
    fileprivate var writes: Bool { false }
    fileprivate func why() -> CKError { .signedOut }
    fileprivate func fails(_ e: CKError) {}
    open override func main() { fails(isCancelled ? CKError(.operationCancelled) : why()) }
}
open class CKOperationGroup: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    @_foreign("CKOperationGroupTransferSize") public enum TransferSize: Int, Sendable { case unknown, kilobytes, megabytes, tensOfMegabytes, hundredsOfMegabytes, gigabytes, tensOfGigabytes, hundredsOfGigabytes }
    public let operationGroupID: String
    open var defaultConfiguration: CKOperation.Configuration! = .init(), name: String?, quantity = 0, expectedSendSize = TransferSize.unknown, expectedReceiveSize = TransferSize.unknown
    public override init() { operationGroupID = CKOperation.newID(); super.init() }
    private init(like g: CKOperationGroup) {
        operationGroupID = g.operationGroupID
        super.init()
        (defaultConfiguration, name, quantity, expectedSendSize, expectedReceiveSize) = (g.defaultConfiguration.map(CKOperation.Configuration.init(like:)), g.name, g.quantity, g.expectedSendSize, g.expectedReceiveSize)
    }
    open func copy(with zone: NSZone? = nil) -> Any { CKOperationGroup(like: self) }
    open override var description: String { _said("CKOperationGroup", "operationGroupID=\(operationGroupID), defaultConfiguration=\(defaultConfiguration.map { "\($0)" } ?? "(null)")\(name.map { ", name=\($0)" } ?? "")") }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(operationGroupID, forKey: "OperationGroupID"); c.encode(name, forKey: "Name"); c.encode(quantity, forKey: "Quantity"); c.encode(expectedSendSize.rawValue, forKey: "ExpectedSendSize"); c.encode(expectedReceiveSize.rawValue, forKey: "ExpectedReceiveSize") }
    public required init(coder c: NSCoder) {
        operationGroupID = c.decodeObject(of: NSString.self, forKey: "OperationGroupID") as String? ?? CKOperation.newID()
        super.init()
        (name, quantity) = (c.decodeObject(of: NSString.self, forKey: "Name") as String?, c.decodeInteger(forKey: "Quantity"))
        (expectedSendSize, expectedReceiveSize) = (TransferSize(rawValue: c.decodeInteger(forKey: "ExpectedSendSize")) ?? .unknown, TransferSize(rawValue: c.decodeInteger(forKey: "ExpectedReceiveSize")) ?? .unknown)
    }
}
open class CKDatabaseOperation: CKOperation, @unchecked Sendable {
    open var database: CKDatabase?
    fileprivate override func why() -> CKError { (database ?? CKContainer.default().privateCloudDatabase).why(writes: writes) }
}
open class CKFetchRecordsOperation: CKDatabaseOperation, @unchecked Sendable {
    open var recordIDs: [CKRecord.ID]?, desiredKeys: [CKRecord.FieldKey]?, perRecordProgressBlock: ((CKRecord.ID, Double) -> Void)?, perRecordResultBlock: ((CKRecord.ID, Result<CKRecord, any Error>) -> Void)?, fetchRecordsResultBlock: ((Result<Void, any Error>) -> Void)?, perRecordCompletionBlock: ((CKRecord?, CKRecord.ID?, (any Error)?) -> Void)?, fetchRecordsCompletionBlock: (([CKRecord.ID: CKRecord]?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(recordIDs i: [CKRecord.ID]) { self.init(); recordIDs = i }
    open class func fetchCurrentUserRecordOperation() -> Self { unready("the record of a signed-in person") }
    fileprivate override func fails(_ e: CKError) { fetchRecordsResultBlock?(.failure(e)); fetchRecordsCompletionBlock?(nil, e) }
}
open class CKModifyRecordsOperation: CKDatabaseOperation, @unchecked Sendable {
    @_foreign("CKRecordSavePolicy") public enum RecordSavePolicy: Int, Sendable { case ifServerRecordUnchanged, changedKeys, allKeys }
    open var recordsToSave: [CKRecord]?, recordIDsToDelete: [CKRecord.ID]?, savePolicy = RecordSavePolicy.ifServerRecordUnchanged, clientChangeTokenData: Data?, isAtomic = true, perRecordProgressBlock: ((CKRecord, Double) -> Void)?
    open var perRecordSaveBlock: ((CKRecord.ID, Result<CKRecord, any Error>) -> Void)?, perRecordDeleteBlock: ((CKRecord.ID, Result<Void, any Error>) -> Void)?, modifyRecordsResultBlock: ((Result<Void, any Error>) -> Void)?, perRecordCompletionBlock: ((CKRecord, (any Error)?) -> Void)?, modifyRecordsCompletionBlock: (([CKRecord]?, [CKRecord.ID]?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(recordsToSave s: [CKRecord]? = nil, recordIDsToDelete d: [CKRecord.ID]? = nil) { self.init(); (recordsToSave, recordIDsToDelete) = (s, d) }
    fileprivate override var writes: Bool { true }
    fileprivate override func fails(_ e: CKError) { modifyRecordsResultBlock?(.failure(e)); modifyRecordsCompletionBlock?(nil, nil, e) }
}
open class CKQueryOperation: CKDatabaseOperation, @unchecked Sendable {
    open class Cursor: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable { private override init() {}; public static var supportsSecureCoding: Bool { true }; public required init?(coder: NSCoder) { nil }; open func encode(with c: NSCoder) {}; public func copy(with: NSZone? = nil) -> Any { self } }
    public static let maximumResults = 0
    open var query: CKQuery?, cursor: Cursor?, zoneID: CKRecordZone.ID?, resultsLimit = 0, desiredKeys: [CKRecord.FieldKey]?, recordMatchedBlock: ((CKRecord.ID, Result<CKRecord, any Error>) -> Void)?, queryResultBlock: ((Result<Cursor?, any Error>) -> Void)?, recordFetchedBlock: ((CKRecord) -> Void)?, queryCompletionBlock: ((Cursor?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(query q: CKQuery) { self.init(); query = q }
    public convenience init(cursor c: Cursor) { self.init(); cursor = c }
    fileprivate override func fails(_ e: CKError) { queryResultBlock?(.failure(e)); queryCompletionBlock?(nil, e) }
}
open class CKFetchRecordZonesOperation: CKDatabaseOperation, @unchecked Sendable {
    open var recordZoneIDs: [CKRecordZone.ID]?, perRecordZoneResultBlock: ((CKRecordZone.ID, Result<CKRecordZone, any Error>) -> Void)?, fetchRecordZonesResultBlock: ((Result<Void, any Error>) -> Void)?, fetchRecordZonesCompletionBlock: (([CKRecordZone.ID: CKRecordZone]?, (any Error)?) -> Void)?
    open class func fetchAllRecordZonesOperation() -> Self { self.init() }
    public required override init() { super.init() }
    public convenience init(recordZoneIDs i: [CKRecordZone.ID]) { self.init(); recordZoneIDs = i }
    fileprivate override func fails(_ e: CKError) { fetchRecordZonesResultBlock?(.failure(e)); fetchRecordZonesCompletionBlock?(nil, e) }
}
open class CKModifyRecordZonesOperation: CKDatabaseOperation, @unchecked Sendable {
    open var recordZonesToSave: [CKRecordZone]?, recordZoneIDsToDelete: [CKRecordZone.ID]?, perRecordZoneSaveBlock: ((CKRecordZone.ID, Result<CKRecordZone, any Error>) -> Void)?, perRecordZoneDeleteBlock: ((CKRecordZone.ID, Result<Void, any Error>) -> Void)?, modifyRecordZonesResultBlock: ((Result<Void, any Error>) -> Void)?, modifyRecordZonesCompletionBlock: (([CKRecordZone]?, [CKRecordZone.ID]?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(recordZonesToSave s: [CKRecordZone]? = nil, recordZoneIDsToDelete d: [CKRecordZone.ID]? = nil) { self.init(); (recordZonesToSave, recordZoneIDsToDelete) = (s, d) }
    fileprivate override var writes: Bool { true }
    fileprivate override func fails(_ e: CKError) { modifyRecordZonesResultBlock?(.failure(e)); modifyRecordZonesCompletionBlock?(nil, nil, e) }
}
open class CKFetchDatabaseChangesOperation: CKDatabaseOperation, @unchecked Sendable {
    open var previousServerChangeToken: CKServerChangeToken?, resultsLimit = 0, fetchAllChanges = true, recordZoneWithIDChangedBlock: ((CKRecordZone.ID) -> Void)?, recordZoneWithIDWasDeletedBlock: ((CKRecordZone.ID) -> Void)?, recordZoneWithIDWasPurgedBlock: ((CKRecordZone.ID) -> Void)?, recordZoneWithIDWasDeletedDueToUserEncryptedDataResetBlock: ((CKRecordZone.ID) -> Void)?, changeTokenUpdatedBlock: ((CKServerChangeToken) -> Void)?, fetchDatabaseChangesResultBlock: ((Result<(serverChangeToken: CKServerChangeToken, moreComing: Bool), any Error>) -> Void)?, fetchDatabaseChangesCompletionBlock: ((CKServerChangeToken?, Bool, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(previousServerChangeToken t: CKServerChangeToken?) { self.init(); previousServerChangeToken = t }
    fileprivate override func fails(_ e: CKError) { fetchDatabaseChangesResultBlock?(.failure(e)); fetchDatabaseChangesCompletionBlock?(nil, false, e) }
}
open class CKFetchRecordZoneChangesOperation: CKDatabaseOperation, @unchecked Sendable {
    open class ZoneConfiguration: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        open var previousServerChangeToken: CKServerChangeToken?, resultsLimit = 0, desiredKeys: [CKRecord.FieldKey]?
        public override init() { super.init() }
        public convenience init(previousServerChangeToken: CKServerChangeToken? = nil, resultsLimit: Int? = nil, desiredKeys: [CKRecord.FieldKey]? = nil) { self.init(); (self.previousServerChangeToken, self.resultsLimit, self.desiredKeys) = (previousServerChangeToken, resultsLimit ?? 0, desiredKeys) }
        public static var supportsSecureCoding: Bool { true }
        public required init?(coder c: NSCoder) {
            super.init()
            (previousServerChangeToken, resultsLimit) = (c.decodeObject(of: CKServerChangeToken.self, forKey: "PreviousServerChangeToken"), c.decodeInteger(forKey: "ResultsLimit"))
            desiredKeys = c.decodeObject(of: [NSArray.self, NSString.self], forKey: "DesiredKeys") as? [CKRecord.FieldKey]
        }
        open func encode(with c: NSCoder) { c.encode(previousServerChangeToken, forKey: "PreviousServerChangeToken"); c.encode(resultsLimit, forKey: "ResultsLimit"); c.encode(desiredKeys, forKey: "DesiredKeys") }
        open func copy(with zone: NSZone? = nil) -> Any { ZoneConfiguration(previousServerChangeToken: previousServerChangeToken, resultsLimit: resultsLimit, desiredKeys: desiredKeys) }
    }
    open var recordZoneIDs: [CKRecordZone.ID]?, configurationsByRecordZoneID: [CKRecordZone.ID: ZoneConfiguration]?, fetchAllChanges = true, recordWasChangedBlock: ((CKRecord.ID, Result<CKRecord, any Error>) -> Void)?, recordChangedBlock: ((CKRecord) -> Void)?, recordWithIDWasDeletedBlock: ((CKRecord.ID, CKRecord.RecordType) -> Void)?
    open var recordZoneChangeTokensUpdatedBlock: ((CKRecordZone.ID, CKServerChangeToken?, Data?) -> Void)?, recordZoneFetchResultBlock: ((CKRecordZone.ID, Result<(serverChangeToken: CKServerChangeToken, clientChangeTokenData: Data?, moreComing: Bool), any Error>) -> Void)?, fetchRecordZoneChangesResultBlock: ((Result<Void, any Error>) -> Void)?, fetchRecordZoneChangesCompletionBlock: (((any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(recordZoneIDs i: [CKRecordZone.ID]? = nil, configurationsByRecordZoneID c: [CKRecordZone.ID: ZoneConfiguration]? = nil) { self.init(); (recordZoneIDs, configurationsByRecordZoneID) = (i, c) }
    public typealias ZoneOptions = ZoneConfiguration
    open var optionsByRecordZoneID: [CKRecordZone.ID: ZoneOptions]? { get { configurationsByRecordZoneID } set { configurationsByRecordZoneID = newValue } }
    open var recordZoneFetchCompletionBlock: ((CKRecordZone.ID, CKServerChangeToken?, Data?, Bool, (any Error)?) -> Void)?
    public convenience init(recordZoneIDs i: [CKRecordZone.ID], optionsByRecordZoneID c: [CKRecordZone.ID: ZoneOptions]?) { self.init(recordZoneIDs: i, configurationsByRecordZoneID: c) }
    fileprivate override func fails(_ e: CKError) { fetchRecordZoneChangesResultBlock?(.failure(e)); fetchRecordZoneChangesCompletionBlock?(e) }
}
open class CKModifySubscriptionsOperation: CKDatabaseOperation, @unchecked Sendable {
    open var subscriptionsToSave: [CKSubscription]?, subscriptionIDsToDelete: [CKSubscription.ID]?, perSubscriptionSaveBlock: ((CKSubscription.ID, Result<CKSubscription, any Error>) -> Void)?, perSubscriptionDeleteBlock: ((CKSubscription.ID, Result<Void, any Error>) -> Void)?, modifySubscriptionsResultBlock: ((Result<Void, any Error>) -> Void)?, modifySubscriptionsCompletionBlock: (([CKSubscription]?, [String]?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(subscriptionsToSave s: [CKSubscription]? = nil, subscriptionIDsToDelete d: [CKSubscription.ID]? = nil) { self.init(); (subscriptionsToSave, subscriptionIDsToDelete) = (s, d) }
    fileprivate override var writes: Bool { true }
    fileprivate override func fails(_ e: CKError) { modifySubscriptionsResultBlock?(.failure(e)); modifySubscriptionsCompletionBlock?(nil, nil, e) }
}
open class CKFetchSubscriptionsOperation: CKDatabaseOperation, @unchecked Sendable {
    open var subscriptionIDs: [CKSubscription.ID]?, perSubscriptionResultBlock: ((CKSubscription.ID, Result<CKSubscription, any Error>) -> Void)?, fetchSubscriptionsResultBlock: ((Result<Void, any Error>) -> Void)?, fetchSubscriptionCompletionBlock: (([CKSubscription.ID: CKSubscription]?, (any Error)?) -> Void)?
    public required override init() { super.init() }
    public convenience init(subscriptionIDs i: [CKSubscription.ID]) { self.init(); subscriptionIDs = i }
    open class func fetchAllSubscriptionsOperation() -> Self { self.init() }
    fileprivate override var writes: Bool { true }
    fileprivate override func fails(_ e: CKError) { fetchSubscriptionsResultBlock?(.failure(e)); fetchSubscriptionCompletionBlock?(nil, e) }
}
/// Of one zone, as it was before several could be asked for at once
open class CKFetchRecordChangesOperation: CKDatabaseOperation, @unchecked Sendable {
    open var recordZoneID: CKRecordZone.ID?, previousServerChangeToken: CKServerChangeToken?, desiredKeys: [String]?, resultsLimit = 0, recordChangedBlock: ((CKRecord) -> Void)?, recordWithIDWasDeletedBlock: ((CKRecord.ID) -> Void)?, fetchRecordChangesCompletionBlock: ((CKServerChangeToken?, Data?, (any Error)?) -> Void)?
    open var moreComing: Bool { false }
    public override init() { super.init() }
    public convenience init(recordZoneID z: CKRecordZone.ID, previousServerChangeToken t: CKServerChangeToken?) { self.init(); (recordZoneID, previousServerChangeToken) = (z, t) }
    fileprivate override func fails(_ e: CKError) { fetchRecordChangesCompletionBlock?(nil, nil, e) }
}
open class CKFetchWebAuthTokenOperation: CKDatabaseOperation, @unchecked Sendable {
    open var apiToken: String?, fetchWebAuthTokenResultBlock: ((Result<String, any Error>) -> Void)?, fetchWebAuthTokenCompletionBlock: ((String?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(apiToken t: String) { self.init(); apiToken = t }
    public convenience init(APIToken t: String) { self.init(apiToken: t) }
    fileprivate override var writes: Bool { true }
    fileprivate override func fails(_ e: CKError) { fetchWebAuthTokenResultBlock?(.failure(e)); fetchWebAuthTokenCompletionBlock?(nil, e) }
}
open class CKAcceptSharesOperation: CKOperation, @unchecked Sendable {
    open var shareMetadatas: [CKShare.Metadata]?, perShareResultBlock: ((CKShare.Metadata, Result<CKShare, any Error>) -> Void)?, acceptSharesResultBlock: ((Result<Void, any Error>) -> Void)?, perShareCompletionBlock: ((CKShare.Metadata, CKShare?, (any Error)?) -> Void)?, acceptSharesCompletionBlock: (((any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(shareMetadatas m: [CKShare.Metadata]) { self.init(); shareMetadatas = m }
    fileprivate override func fails(_ e: CKError) { acceptSharesResultBlock?(.failure(e)); acceptSharesCompletionBlock?(e) }
}
open class CKFetchShareMetadataOperation: CKOperation, @unchecked Sendable {
    open var shareURLs: [URL]?, shouldFetchRootRecord = false, rootRecordDesiredKeys: [CKRecord.FieldKey]?, perShareMetadataResultBlock: ((URL, Result<CKShare.Metadata, any Error>) -> Void)?, fetchShareMetadataResultBlock: ((Result<Void, any Error>) -> Void)?, perShareMetadataBlock: ((URL, CKShare.Metadata?, (any Error)?) -> Void)?, fetchShareMetadataCompletionBlock: (((any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(shareURLs u: [URL]) { self.init(); shareURLs = u }
    public convenience init(share u: [URL]) { self.init(shareURLs: u) }
    fileprivate override func fails(_ e: CKError) { fetchShareMetadataResultBlock?(.failure(e)); fetchShareMetadataCompletionBlock?(e) }
}
open class CKFetchShareParticipantsOperation: CKOperation, @unchecked Sendable {
    open var userIdentityLookupInfos: [CKUserIdentity.LookupInfo]?, perShareParticipantResultBlock: ((CKUserIdentity.LookupInfo, Result<CKShare.Participant, any Error>) -> Void)?, fetchShareParticipantsResultBlock: ((Result<Void, any Error>) -> Void)?, shareParticipantFetchedBlock: ((CKShare.Participant) -> Void)?, fetchShareParticipantsCompletionBlock: (((any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(userIdentityLookupInfos i: [CKUserIdentity.LookupInfo]) { self.init(); userIdentityLookupInfos = i }
    fileprivate override func fails(_ e: CKError) { fetchShareParticipantsResultBlock?(.failure(e)); fetchShareParticipantsCompletionBlock?(e) }
}
open class CKShareRequestAccessOperation: CKOperation, @unchecked Sendable {
    open var shareURLs: [URL]?, perShareAccessRequestResultBlock: ((URL, Result<Void, any Error>) -> Void)?, shareAccessRequestResultBlock: ((Result<Void, any Error>) -> Void)?
    public override init() { super.init() }
    public convenience init(shareURLs u: [URL]) { self.init(); shareURLs = u }
    fileprivate override func fails(_ e: CKError) { shareAccessRequestResultBlock?(.failure(e)) }
}
open class CKDiscoverUserIdentitiesOperation: CKOperation, @unchecked Sendable {
    open var userIdentityLookupInfos: [CKUserIdentity.LookupInfo] = [], userIdentityDiscoveredBlock: ((CKUserIdentity, CKUserIdentity.LookupInfo) -> Void)?, discoverUserIdentitiesResultBlock: ((Result<Void, any Error>) -> Void)?, discoverUserIdentitiesCompletionBlock: (((any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(userIdentityLookupInfos i: [CKUserIdentity.LookupInfo]) { self.init(); userIdentityLookupInfos = i }
    fileprivate override func fails(_ e: CKError) { discoverUserIdentitiesResultBlock?(.failure(e)); discoverUserIdentitiesCompletionBlock?(e) }
}
open class CKDiscoverAllUserIdentitiesOperation: CKOperation, @unchecked Sendable {
    open var userIdentityDiscoveredBlock: ((CKUserIdentity) -> Void)?, discoverAllUserIdentitiesResultBlock: ((Result<Void, any Error>) -> Void)?, discoverAllUserIdentitiesCompletionBlock: (((any Error)?) -> Void)?
    public override init() { super.init() }
    fileprivate override func fails(_ e: CKError) { discoverAllUserIdentitiesResultBlock?(.failure(e)); discoverAllUserIdentitiesCompletionBlock?(e) }
}
