// The engine that keeps an app's own data and iCloud's alike. What an app has changed waits in it and is kept by the app between two runs, as
// anywhere; the changes never leave, because nobody is signed in.

@_foreign public enum CKSyncEngineAccountChangeType: Int, Sendable { case signIn, signOut, switchAccounts }
@_foreign public enum CKSyncEngineZoneDeletionReason: Int, Sendable { case deleted, purged, encryptedDataReset }
@_foreign public enum CKSyncEngineSyncReason: Int, Sendable { case scheduled, manual }
@_foreign public enum CKSyncEnginePendingRecordZoneChangeType: Int, Sendable { case saveRecord, deleteRecord }
@_foreign public enum CKSyncEnginePendingDatabaseChangeType: Int, Sendable { case saveZone, deleteZone }
@_foreign public enum CKSyncEngineEventType: Int, Sendable { case stateUpdate, accountChange, fetchedDatabaseChanges, fetchedRecordZoneChanges, sentDatabaseChanges, sentRecordZoneChanges, willFetchChanges, willFetchRecordZoneChanges, didFetchRecordZoneChanges, didFetchChanges, willSendChanges, didSendChanges }

/// What says of itself what it has
public protocol _CKSays: CustomStringConvertible {}
extension _CKSays { public var description: String { "\(type(of: self))(\(Mirror(reflecting: self).children.map { "\($0.label ?? ""): \($0.value)" }.joined(separator: ", ")))" } }

extension CKOperationGroup { fileprivate convenience init(_ n: String) { self.init(); name = n } }

public protocol CKSyncEngineDelegate: AnyObject, Sendable {
    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async
    func nextRecordZoneChangeBatch(_ context: CKSyncEngine.SendChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.RecordZoneChangeBatch?
    func nextFetchChangesOptions(_ context: CKSyncEngine.FetchChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.FetchChangesOptions
}
extension CKSyncEngineDelegate { public func nextFetchChangesOptions(_ c: CKSyncEngine.FetchChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.FetchChangesOptions { c.options } }

public final class CKSyncEngine: CustomStringConvertible, @unchecked Sendable {
    public struct Configuration: _CKSays, @unchecked Sendable {
        public var database: CKDatabase, stateSerialization: State.Serialization?, delegate: any CKSyncEngineDelegate, automaticallySync = true, subscriptionID: CKSubscription.ID?
        public init(database d: CKDatabase, stateSerialization s: State.Serialization?, delegate e: any CKSyncEngineDelegate) { (database, stateSerialization, delegate) = (d, s, e) }
    }
    public enum SyncReason: Hashable, Sendable, CustomStringConvertible { case scheduled, manual; public var description: String { self == .scheduled ? "scheduled" : "manual" } }
    public enum PendingRecordZoneChange: Hashable, @unchecked Sendable, CustomStringConvertible {
        case saveRecord(CKRecord.ID), deleteRecord(CKRecord.ID)
        fileprivate var id: CKRecord.ID { switch self { case .saveRecord(let i), .deleteRecord(let i): i } }
        public var description: String { if case .saveRecord = self { "saveRecord(\(id))" } else { "deleteRecord(\(id))" } }
    }
    public enum PendingDatabaseChange: Hashable, @unchecked Sendable, CustomStringConvertible {
        case saveZone(CKRecordZone), deleteZone(CKRecordZone.ID)
        fileprivate var id: CKRecordZone.ID { switch self { case .saveZone(let z): z.zoneID; case .deleteZone(let i): i } }
        private var saves: Bool { if case .saveZone = self { true } else { false } }
        public static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.saves == b.saves }
        public func hash(into h: inout Hasher) { h.combine(id); h.combine(saves) }
        public var description: String { saves ? "saveZone(\(id))" : "deleteZone(\(id))" }
    }
    /// What waits to be sent. Of one record only what was said of it last counts.
    public final class State: @unchecked Sendable {
        public struct Serialization: Codable, @unchecked Sendable {
            fileprivate var saves: [Data] = [], deletes: [Data] = [], zones: [Data] = [], gone: [Data] = [], more = false
            fileprivate init(_ s: State) {
                func kept(_ o: NSObject) -> Data { (try? NSKeyedArchiver.archivedData(withRootObject: o, requiringSecureCoding: true)) ?? Data() }
                for c in s.records { if case .saveRecord(let i) = c { saves.append(kept(i)) } else { deletes.append(kept(c.id)) } }
                for c in s.zones { if case .saveZone(let z) = c { zones.append(kept(z)) } else { gone.append(kept(c.id)) } }
                more = s.more
            }
        }
        private let lock = NSLock()
        fileprivate var records: [PendingRecordZoneChange] = [], zones: [PendingDatabaseChange] = [], more = false
        fileprivate weak var engine: CKSyncEngine?
        fileprivate init(_ s: Serialization?) {
            guard let s else { return }
            func back<T: NSObject & NSSecureCoding>(_ all: [Data], _: T.Type) -> [T] { all.compactMap { try? NSKeyedUnarchiver.unarchivedObject(ofClass: T.self, from: $0) } }
            records = back(s.saves, CKRecord.ID.self).map { .saveRecord($0) } + back(s.deletes, CKRecord.ID.self).map { .deleteRecord($0) }
            zones = back(s.zones, CKRecordZone.self).map { .saveZone($0) } + back(s.gone, CKRecordZone.ID.self).map { .deleteZone($0) }
            more = s.more
        }
        private func change(_ f: () -> Void) { lock.withLock(f); engine?.tells(.stateUpdate(.init(stateSerialization: Serialization(self)))) }
        public var pendingRecordZoneChanges: [PendingRecordZoneChange] { lock.withLock { records } }
        public var pendingDatabaseChanges: [PendingDatabaseChange] { lock.withLock { zones } }
        public var hasPendingUntrackedChanges: Bool { get { lock.withLock { more } } set { change { more = newValue } } }
        public var zoneIDsWithUnfetchedServerChanges: [CKRecordZone.ID] { [] }
        public func add(pendingRecordZoneChanges all: [PendingRecordZoneChange]) { change { for c in all where !records.contains(c) { records.removeAll { $0.id == c.id }; records.append(c) } } }
        public func remove(pendingRecordZoneChanges all: [PendingRecordZoneChange]) { change { records.removeAll { all.contains($0) } } }
        public func add(pendingDatabaseChanges all: [PendingDatabaseChange]) { change { for c in all where !zones.contains(c) { zones.removeAll { $0.id == c.id }; zones.append(c) } } }
        public func remove(pendingDatabaseChanges all: [PendingDatabaseChange]) { change { zones.removeAll { all.contains($0) } } }
    }
    public struct FetchChangesOptions: CustomStringConvertible, @unchecked Sendable {
        public enum Scope: Hashable, CustomStringConvertible, @unchecked Sendable {
            case all, allExcluding([CKRecordZone.ID]), zoneIDs([CKRecordZone.ID])
            public func contains(_ i: CKRecordZone.ID) -> Bool { switch self { case .all: true; case .allExcluding(let a): !a.contains(i); case .zoneIDs(let a): a.contains(i) } }
            public var description: String { switch self { case .all: "all"; case .allExcluding(let a): "allExcluding(\(a.map(\._short).joined(separator: ", ")))"; case .zoneIDs(let a): "zoneIDs(\(a.map(\._short).joined(separator: ", ")))" } }
            fileprivate var some: String { if case .zoneIDs = self { "SpecificZones-" } else { "" } }
        }
        public var scope: Scope, operationGroup: CKOperationGroup, prioritizedZoneIDs: [CKRecordZone.ID] = []
        public init(scope s: Scope = .all, operationGroup g: CKOperationGroup? = nil) { (scope, operationGroup) = (s, g ?? CKOperationGroup("CKSyncEngine-FetchChanges-\(s.some)Manual")) }
        public var description: String { "<FetchChangesOptions scope=\(scope) group=\(operationGroup.name ?? "(null)") groupID=\(operationGroup.operationGroupID)>" }
    }
    public struct SendChangesOptions: CustomStringConvertible, @unchecked Sendable {
        public enum Scope: Hashable, CustomStringConvertible, @unchecked Sendable {
            case all, allExcluding([CKRecordZone.ID]), zoneIDs([CKRecordZone.ID]), recordIDs([CKRecord.ID])
            public func contains(_ i: CKRecord.ID) -> Bool { switch self { case .all: true; case .allExcluding(let a): !a.contains(i.zoneID); case .zoneIDs(let a): a.contains(i.zoneID); case .recordIDs(let a): a.contains(i) } }
            public func contains(_ c: PendingRecordZoneChange) -> Bool { contains(c.id) }
            public var description: String { switch self { case .all: "all"; case .allExcluding(let a): "allExcluding(\(a.map(\._short).joined(separator: ", ")))"; case .zoneIDs(let a): "zoneIDs(\(a.map(\._short).joined(separator: ", ")))"; case .recordIDs(let a): "recordIDs(\(a.map(\._short).joined(separator: ", ")))" } }
            fileprivate var some: String { switch self { case .zoneIDs: "SpecificZones-"; case .recordIDs: "SpecificRecords-"; default: "" } }
        }
        public var scope: Scope, operationGroup: CKOperationGroup
        public init(scope s: Scope = .all, operationGroup g: CKOperationGroup? = nil) { (scope, operationGroup) = (s, g ?? CKOperationGroup("CKSyncEngine-SendChanges-\(s.some)Manual")) }
        public var description: String { "<SendChangesOptions scope=\(scope) group=\(operationGroup.name ?? "(null)") groupID=\(operationGroup.operationGroupID)>" }
    }
    public struct FetchChangesContext: _CKSays, @unchecked Sendable { public let reason: SyncReason, options: FetchChangesOptions }
    public struct SendChangesContext: _CKSays, @unchecked Sendable { public let reason: SyncReason, options: SendChangesOptions }
    /// What goes at once. A server takes no more than 400 things in one.
    public struct RecordZoneChangeBatch: @unchecked Sendable, CustomStringConvertible {
        public var recordsToSave: [CKRecord], recordIDsToDelete: [CKRecord.ID], atomicByZone: Bool
        public init(recordsToSave s: [CKRecord] = [], recordIDsToDelete d: [CKRecord.ID] = [], atomicByZone a: Bool = false) { (recordsToSave, recordIDsToDelete, atomicByZone) = (s, d, a) }
        public init?(pendingChanges all: [PendingRecordZoneChange], recordProvider: @Sendable (CKRecord.ID) async -> CKRecord?) async {
            self.init()
            for c in all where recordsToSave.count + recordIDsToDelete.count < 400 { switch c { case .saveRecord(let i): if let r = await recordProvider(i) { recordsToSave.append(r) }; case .deleteRecord(let i): recordIDsToDelete.append(i) } }
            if recordsToSave.isEmpty && recordIDsToDelete.isEmpty { return nil }
        }
        public var description: String { "RecordZoneChangeBatch(recordsToSave: \(recordsToSave.map(\.recordID)), recordIDsToDelete: \(recordIDsToDelete), atomicByZone: \(atomicByZone))" }
    }
    public enum Event: @unchecked Sendable, CustomStringConvertible {
        case stateUpdate(StateUpdate), accountChange(AccountChange), fetchedDatabaseChanges(FetchedDatabaseChanges), fetchedRecordZoneChanges(FetchedRecordZoneChanges), sentDatabaseChanges(SentDatabaseChanges), sentRecordZoneChanges(SentRecordZoneChanges)
        case willFetchChanges(WillFetchChanges), willFetchRecordZoneChanges(WillFetchRecordZoneChanges), didFetchRecordZoneChanges(DidFetchRecordZoneChanges), didFetchChanges(DidFetchChanges), willSendChanges(WillSendChanges), didSendChanges(DidSendChanges)
        public struct StateUpdate: _CKSays, @unchecked Sendable { public let stateSerialization: State.Serialization }
        public struct AccountChange: _CKSays, @unchecked Sendable { public enum ChangeType: Equatable, @unchecked Sendable { case signIn(currentUser: CKRecord.ID), signOut(previousUser: CKRecord.ID), switchAccounts(previousUser: CKRecord.ID, currentUser: CKRecord.ID) }; public let changeType: ChangeType }
        public struct WillFetchChanges: _CKSays, @unchecked Sendable { public let context: FetchChangesContext }
        public struct DidFetchChanges: _CKSays, @unchecked Sendable { public let context: FetchChangesContext }
        public struct FetchedDatabaseChanges: _CKSays, @unchecked Sendable { public let modifications: [CKDatabase.DatabaseChange.Modification], deletions: [CKDatabase.DatabaseChange.Deletion] }
        public struct WillFetchRecordZoneChanges: _CKSays, @unchecked Sendable { public let zoneID: CKRecordZone.ID }
        public struct DidFetchRecordZoneChanges: _CKSays, @unchecked Sendable { public let zoneID: CKRecordZone.ID, error: CKError? }
        public struct FetchedRecordZoneChanges: _CKSays, @unchecked Sendable { public let modifications: [CKDatabase.RecordZoneChange.Modification], deletions: [CKDatabase.RecordZoneChange.Deletion] }
        public struct WillSendChanges: _CKSays, @unchecked Sendable { public let context: SendChangesContext }
        public struct DidSendChanges: _CKSays, @unchecked Sendable { public let context: SendChangesContext }
        public struct SentDatabaseChanges: _CKSays, @unchecked Sendable { public struct FailedZoneSave: _CKSays, @unchecked Sendable { public let zone: CKRecordZone, error: CKError }; public let savedZones: [CKRecordZone], failedZoneSaves: [FailedZoneSave], deletedZoneIDs: [CKRecordZone.ID], failedZoneDeletes: [CKRecordZone.ID: CKError] }
        public struct SentRecordZoneChanges: _CKSays, @unchecked Sendable { public struct FailedRecordSave: _CKSays, @unchecked Sendable { public let record: CKRecord, error: CKError }; public let savedRecords: [CKRecord], failedRecordSaves: [FailedRecordSave], deletedRecordIDs: [CKRecord.ID], failedRecordDeletes: [CKRecord.ID: CKError] }
        public var description: String { Mirror(reflecting: self).children.first?.label ?? "" }
    }

    public let database: CKDatabase, state: State
    private weak var delegate: (any CKSyncEngineDelegate)?
    private var last: Task<Void, Never>?
    private let lock = NSLock()
    public init(_ c: Configuration) { (database, state, delegate) = (c.database, State(c.stateSerialization), c.delegate); state.engine = self }
    /// The delegate hears of one thing after the other, never of two at once.
    fileprivate func tells(_ e: Event) { lock.withLock { let before = last; last = Task { await before?.value; await self.delegate?.handleEvent(e, syncEngine: self) } } }
    private func refused() async throws { await lock.withLock { last }?.value; throw CKError.signedOut }
    public func fetchChanges(_ o: FetchChangesOptions = .init()) async throws { try await refused() }
    public func sendChanges(_ o: SendChangesOptions = .init()) async throws { try await refused() }
    public func cancelOperations() async {}
    public var description: String { "CKSyncEngine(database: \(database))" }
}
