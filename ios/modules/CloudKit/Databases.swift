// The way to iCloud, which ends at once: nobody is signed in, as on a simulator without an account. What is a person's own can't be had
// without one. What is public could be read by anybody, but only from Apple's servers.

public let CKAccountChangedNotification = NSNotification.Name.CKAccountChanged
extension NSNotification.Name { public static let CKAccountChanged = NSNotification.Name("CKAccountChangedNotification") }
@_foreign public enum CKAccountStatus: Int, Sendable { case couldNotDetermine, available, restricted, noAccount, temporarilyUnavailable }

open class CKContainer: NSObject, @unchecked Sendable {
    public typealias ApplicationPermissions = CKApplicationPermissions
    public typealias ApplicationPermissionStatus = CKApplicationPermissionStatus
    public let containerIdentifier: String?
    private static let own = CKContainer(identifier: "iCloud." + (Bundle.main.bundleIdentifier ?? ""))
    public init(identifier: String) { containerIdentifier = identifier }
    open class func `default`() -> CKContainer { own }
    public let privateCloudDatabase = CKDatabase(.private), publicCloudDatabase = CKDatabase(.public), sharedCloudDatabase = CKDatabase(.shared)
    open func database(with s: CKDatabase.Scope) -> CKDatabase { s == .public ? publicCloudDatabase : s == .private ? privateCloudDatabase : sharedCloudDatabase }
    open func add(_ o: CKOperation) { CKDatabase.line.addOperation(o) }

    open func accountStatus(completionHandler f: @escaping @Sendable (CKAccountStatus, (any Error)?) -> Void) { DispatchQueue.global().async { f(.noAccount, nil) } }
    open func accountStatus() async throws -> CKAccountStatus { await Task.yield(); return .noAccount }
    private func none<T>(_ f: @escaping @Sendable (T?, (any Error)?) -> Void) { DispatchQueue.global().async { f(nil, CKError.signedOut) } }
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
@_foreign public struct CKApplicationPermissions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let userDiscoverability = Self(rawValue: 1) }
@_foreign public enum CKApplicationPermissionStatus: Int, Sendable { case initialState, couldNotComplete, denied, granted }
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

    public enum RecordSavePolicy: Int, Sendable { case ifServerRecordUnchanged, changedKeys, allKeys }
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
    open func databaseChanges(since t: CKServerChangeToken?, resultsLimit: Int? = nil) async throws -> (modifications: [DatabaseChange.Modification], deletions: [DatabaseChange.Deletion], changeToken: CKServerChangeToken, moreComing: Bool) { try await no() }
    open func recordZoneChanges(inZoneWith z: CKRecordZone.ID, since t: CKServerChangeToken?, desiredKeys: [CKRecord.FieldKey]? = nil, resultsLimit: Int? = nil) async throws -> (modificationResultsByID: [CKRecord.ID: Result<RecordZoneChange.Modification, any Error>], deletions: [RecordZoneChange.Deletion], changeToken: CKServerChangeToken, moreComing: Bool) { try await no() }
    public enum DatabaseChange { public struct Modification: Sendable { public let zoneID: CKRecordZone.ID }; public struct Deletion: Sendable { public enum Reason: Int, Sendable { case deleted, purged, encryptedDataReset }; public let zoneID: CKRecordZone.ID, reason: Reason } }
    public enum RecordZoneChange { public struct Modification: @unchecked Sendable { public let record: CKRecord }; public struct Deletion: Sendable { public let recordID: CKRecord.ID, recordType: CKRecord.RecordType } }
}

// MARK: Operations

/// Each says to everybody who waits for it what a database would have said.
open class CKOperation: Operation, @unchecked Sendable {
    public typealias ID = String
    open class Configuration: NSObject, @unchecked Sendable { open var container: CKContainer?, qualityOfService = QualityOfService.default, allowsCellularAccess = true, isLongLived = false, timeoutIntervalForRequest: TimeInterval = 60, timeoutIntervalForResource: TimeInterval = 604_800; public override init() { super.init() } }
    open var configuration: Configuration! = Configuration(), group: CKOperationGroup?, longLivedOperationWasPersistedBlock: (() -> Void)?
    public let operationID: ID = UUID().uuidString
    public override init() { super.init() }
    fileprivate var writes: Bool { false }
    fileprivate func why() -> CKError { .signedOut }
    fileprivate func fails(_ e: CKError) {}
    open override func main() { fails(isCancelled ? CKError(.operationCancelled) : why()) }
}
open class CKOperationGroup: NSObject, @unchecked Sendable { public let operationGroupID = UUID().uuidString; open var defaultConfiguration: CKOperation.Configuration! = .init(), name: String?, quantity = 0; public override init() { super.init() } }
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
    open class Cursor: NSObject, NSCopying, @unchecked Sendable { private override init() {}; public func copy(with: NSZone? = nil) -> Any { self } }
    public static let maximumResults = 0
    open var query: CKQuery?, cursor: Cursor?, zoneID: CKRecordZone.ID?, resultsLimit = 0, desiredKeys: [CKRecord.FieldKey]?, recordMatchedBlock: ((CKRecord.ID, Result<CKRecord, any Error>) -> Void)?, queryResultBlock: ((Result<Cursor?, any Error>) -> Void)?, recordFetchedBlock: ((CKRecord) -> Void)?, queryCompletionBlock: ((Cursor?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(query q: CKQuery) { self.init(); query = q }
    public convenience init(cursor c: Cursor) { self.init(); cursor = c }
    fileprivate override func fails(_ e: CKError) { queryResultBlock?(.failure(e)); queryCompletionBlock?(nil, e) }
}
open class CKFetchRecordZonesOperation: CKDatabaseOperation, @unchecked Sendable {
    open var recordZoneIDs: [CKRecordZone.ID]?, perRecordZoneResultBlock: ((CKRecordZone.ID, Result<CKRecordZone, any Error>) -> Void)?, fetchRecordZonesResultBlock: ((Result<Void, any Error>) -> Void)?
    public override init() { super.init() }
    public convenience init(recordZoneIDs i: [CKRecordZone.ID]) { self.init(); recordZoneIDs = i }
    fileprivate override func fails(_ e: CKError) { fetchRecordZonesResultBlock?(.failure(e)) }
}
open class CKModifyRecordZonesOperation: CKDatabaseOperation, @unchecked Sendable {
    open var recordZonesToSave: [CKRecordZone]?, recordZoneIDsToDelete: [CKRecordZone.ID]?, perRecordZoneSaveBlock: ((CKRecordZone.ID, Result<CKRecordZone, any Error>) -> Void)?, perRecordZoneDeleteBlock: ((CKRecordZone.ID, Result<Void, any Error>) -> Void)?, modifyRecordZonesResultBlock: ((Result<Void, any Error>) -> Void)?, modifyRecordZonesCompletionBlock: (([CKRecordZone]?, [CKRecordZone.ID]?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(recordZonesToSave s: [CKRecordZone]? = nil, recordZoneIDsToDelete d: [CKRecordZone.ID]? = nil) { self.init(); (recordZonesToSave, recordZoneIDsToDelete) = (s, d) }
    fileprivate override var writes: Bool { true }
    fileprivate override func fails(_ e: CKError) { modifyRecordZonesResultBlock?(.failure(e)); modifyRecordZonesCompletionBlock?(nil, nil, e) }
}
open class CKFetchDatabaseChangesOperation: CKDatabaseOperation, @unchecked Sendable {
    open var previousServerChangeToken: CKServerChangeToken?, resultsLimit = 0, fetchAllChanges = true, recordZoneWithIDChangedBlock: ((CKRecordZone.ID) -> Void)?, recordZoneWithIDWasDeletedBlock: ((CKRecordZone.ID) -> Void)?, recordZoneWithIDWasPurgedBlock: ((CKRecordZone.ID) -> Void)?, changeTokenUpdatedBlock: ((CKServerChangeToken) -> Void)?, fetchDatabaseChangesResultBlock: ((Result<(serverChangeToken: CKServerChangeToken, moreComing: Bool), any Error>) -> Void)?, fetchDatabaseChangesCompletionBlock: ((CKServerChangeToken?, Bool, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(previousServerChangeToken t: CKServerChangeToken?) { self.init(); previousServerChangeToken = t }
    fileprivate override func fails(_ e: CKError) { fetchDatabaseChangesResultBlock?(.failure(e)); fetchDatabaseChangesCompletionBlock?(nil, false, e) }
}
open class CKFetchRecordZoneChangesOperation: CKDatabaseOperation, @unchecked Sendable {
    open class ZoneConfiguration: NSObject, @unchecked Sendable { open var previousServerChangeToken: CKServerChangeToken?, resultsLimit = 0, desiredKeys: [CKRecord.FieldKey]?; public override init() { super.init() }; public convenience init(previousServerChangeToken: CKServerChangeToken? = nil, resultsLimit: Int? = nil, desiredKeys: [CKRecord.FieldKey]? = nil) { self.init(); (self.previousServerChangeToken, self.resultsLimit, self.desiredKeys) = (previousServerChangeToken, resultsLimit ?? 0, desiredKeys) } }
    open var recordZoneIDs: [CKRecordZone.ID]?, configurationsByRecordZoneID: [CKRecordZone.ID: ZoneConfiguration]?, fetchAllChanges = true, recordWasChangedBlock: ((CKRecord.ID, Result<CKRecord, any Error>) -> Void)?, recordChangedBlock: ((CKRecord) -> Void)?, recordWithIDWasDeletedBlock: ((CKRecord.ID, CKRecord.RecordType) -> Void)?
    open var recordZoneChangeTokensUpdatedBlock: ((CKRecordZone.ID, CKServerChangeToken?, Data?) -> Void)?, recordZoneFetchResultBlock: ((CKRecordZone.ID, Result<(serverChangeToken: CKServerChangeToken, clientChangeTokenData: Data?, moreComing: Bool), any Error>) -> Void)?, fetchRecordZoneChangesResultBlock: ((Result<Void, any Error>) -> Void)?, fetchRecordZoneChangesCompletionBlock: (((any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(recordZoneIDs i: [CKRecordZone.ID], configurationsByRecordZoneID c: [CKRecordZone.ID: ZoneConfiguration]? = nil) { self.init(); (recordZoneIDs, configurationsByRecordZoneID) = (i, c) }
    fileprivate override func fails(_ e: CKError) { fetchRecordZoneChangesResultBlock?(.failure(e)); fetchRecordZoneChangesCompletionBlock?(e) }
}
open class CKModifySubscriptionsOperation: CKDatabaseOperation, @unchecked Sendable {
    open var subscriptionsToSave: [CKSubscription]?, subscriptionIDsToDelete: [CKSubscription.ID]?, perSubscriptionSaveBlock: ((CKSubscription.ID, Result<CKSubscription, any Error>) -> Void)?, perSubscriptionDeleteBlock: ((CKSubscription.ID, Result<Void, any Error>) -> Void)?, modifySubscriptionsResultBlock: ((Result<Void, any Error>) -> Void)?, modifySubscriptionsCompletionBlock: (([CKSubscription]?, [String]?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(subscriptionsToSave s: [CKSubscription]? = nil, subscriptionIDsToDelete d: [CKSubscription.ID]? = nil) { self.init(); (subscriptionsToSave, subscriptionIDsToDelete) = (s, d) }
    fileprivate override var writes: Bool { true }
    fileprivate override func fails(_ e: CKError) { modifySubscriptionsResultBlock?(.failure(e)); modifySubscriptionsCompletionBlock?(nil, nil, e) }
}
open class CKAcceptSharesOperation: CKOperation, @unchecked Sendable {
    open var shareMetadatas: [CKShare.Metadata]?, perShareResultBlock: ((CKShare.Metadata, Result<CKShare, any Error>) -> Void)?, acceptSharesResultBlock: ((Result<Void, any Error>) -> Void)?
    public override init() { super.init() }
    public convenience init(shareMetadatas m: [CKShare.Metadata]) { self.init(); shareMetadatas = m }
    fileprivate override func fails(_ e: CKError) { acceptSharesResultBlock?(.failure(e)) }
}

// MARK: Shares

open class CKShare: CKRecord, @unchecked Sendable {
    @_foreign("CKShareParticipantPermission") public enum ParticipantPermission: Int, Sendable { case unknown, none, readOnly, readWrite }
    @_foreign("CKShareParticipantRole") public enum ParticipantRole: Int, Sendable { case unknown, owner, privateUser = 3, publicUser, administrator }
    @_foreign("CKShareParticipantAcceptanceStatus") public enum ParticipantAcceptanceStatus: Int, Sendable { case unknown, pending, accepted, removed }
    public struct SystemFieldKey { public static let title = "cloudkit.title", thumbnailImageData = "cloudkit.thumbnailImageData", shareType = "cloudkit.type" }
    open class Participant: NSObject, @unchecked Sendable { public let role: ParticipantRole, acceptanceStatus = ParticipantAcceptanceStatus.accepted; open var permission: ParticipantPermission; fileprivate init(_ r: ParticipantRole, _ p: ParticipantPermission) { (role, permission) = (r, p) } }
    /// Of a share that somebody was sent. Nobody here is.
    open class Metadata: NSObject, @unchecked Sendable { private override init() {}; public var share: CKShare { unready("a share of iCloud's") }; public var containerIdentifier: String { "" } }
    open var publicPermission = ParticipantPermission.none
    /// Once it is on a server
    open var url: URL? { nil }
    open private(set) var participants: [Participant] = [Participant(.owner, .readWrite)]
    open var owner: Participant { participants[0] }
    open var currentUserParticipant: Participant? { participants[0] }
    public init(rootRecord r: CKRecord, shareID: CKRecord.ID? = nil) { super.init(recordType: CKRecord.SystemType.share, recordID: shareID ?? CKRecord.ID(recordName: "Share-" + UUID().uuidString, zoneID: r.recordID.zoneID)) }
    public init(recordZoneID z: CKRecordZone.ID) { super.init(recordType: CKRecord.SystemType.share, recordID: CKRecord.ID(recordName: "cloudkit.zoneshare", zoneID: z)) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open func addParticipant(_ p: Participant) { participants.append(p) }
    open func removeParticipant(_ p: Participant) { participants.removeAll { $0 === p } }
}
