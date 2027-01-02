// What Core Data has for CloudKit: which records stand for which objects, and who shares them. Without an account there are no records, and
// whoever wants to share something is told that nobody is signed in.

import CloudKit
import CoreData

private var signedOut: CKError { CKError(.notAuthenticated) }
private func later<each T>(_ f: ((repeat (each T)?, (any Error)?) -> Void)?, _: repeat (each T).Type) { if let f { DispatchQueue.global().async { f(repeat nil as (each T)?, signedOut) } } }

extension NSPersistentCloudKitContainerOptions { public final var databaseScope: CKDatabase.Scope { get { CKDatabase.Scope(rawValue: _scope) ?? .private } set { _scope = newValue.rawValue } } }
extension NSPersistentCloudKitContainer {
    public final func record(for i: NSManagedObjectID) -> CKRecord? { nil }
    public final func records(for all: [NSManagedObjectID]) -> [NSManagedObjectID: CKRecord] { [:] }
    public final func recordID(for i: NSManagedObjectID) -> CKRecord.ID? { nil }
    public final func recordIDs(for all: [NSManagedObjectID]) -> [NSManagedObjectID: CKRecord.ID] { [:] }
    public final func fetchShares(matching all: [NSManagedObjectID]) throws -> [NSManagedObjectID: CKShare] { [:] }
    public final func fetchShares(in s: NSPersistentStore? = nil) throws -> [CKShare] { [] }
    public final func share(_ o: [NSManagedObject], to s: CKShare?, completion f: @escaping (Set<NSManagedObjectID>?, CKShare?, CKContainer?, (any Error)?) -> Void) { later(f, Set<NSManagedObjectID>.self, CKShare.self, CKContainer.self) }
    public final func share(_ o: [NSManagedObject], to s: CKShare?) async throws -> (Set<NSManagedObjectID>, CKShare, CKContainer) { throw signedOut }
    public final func acceptShareInvitations(from m: [CKShare.Metadata], into s: NSPersistentStore, completion f: (([CKShare.Metadata]?, (any Error)?) -> Void)? = nil) { later(f, [CKShare.Metadata].self) }
    @discardableResult public final func acceptShareInvitations(from m: [CKShare.Metadata], into s: NSPersistentStore) async throws -> [CKShare.Metadata] { throw signedOut }
    public final func persistUpdatedShare(_ share: CKShare, in s: NSPersistentStore, completion f: ((CKShare?, (any Error)?) -> Void)? = nil) { later(f, CKShare.self) }
    @discardableResult public final func persistUpdatedShare(_ share: CKShare, in s: NSPersistentStore) async throws -> CKShare { throw signedOut }
    public final func fetchParticipants(matching p: [CKUserIdentity.LookupInfo], into s: NSPersistentStore, completion f: @escaping ([CKShare.Participant]?, (any Error)?) -> Void) { later(f, [CKShare.Participant].self) }
    public final func fetchParticipants(matching p: [CKUserIdentity.LookupInfo], into s: NSPersistentStore) async throws -> [CKShare.Participant] { throw signedOut }
    public final func purgeObjectsAndRecordsInZone(with z: CKRecordZone.ID, in s: NSPersistentStore?, completion f: ((CKRecordZone.ID?, (any Error)?) -> Void)? = nil) { later(f, CKRecordZone.ID.self) }
    @discardableResult public final func purgeObjectsAndRecordsInZone(with z: CKRecordZone.ID, in s: NSPersistentStore?) async throws -> CKRecordZone.ID { throw signedOut }
}
