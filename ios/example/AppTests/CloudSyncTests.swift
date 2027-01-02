import CloudKit
import UIKit
import XCTest

/// What an app gets ready for iCloud before anybody signs in: changes that wait, shares, and what a push says.
final class CloudSyncTests: XCTestCase {
    private final class Ears: CKSyncEngineDelegate, @unchecked Sendable {
        let lock = NSLock()
        var states: [CKSyncEngine.State.Serialization] = []
        func handleEvent(_ e: CKSyncEngine.Event, syncEngine: CKSyncEngine) async { if case .stateUpdate(let u) = e { lock.withLock { states.append(u.stateSerialization) } } }
        func nextRecordZoneChangeBatch(_ c: CKSyncEngine.SendChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.RecordZoneChangeBatch? {
            let scope = c.options.scope
            return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: syncEngine.state.pendingRecordZoneChanges.filter { scope.contains($0) }) { CKRecord(recordType: "Note", recordID: $0) }
        }
    }
    private func engine(_ s: CKSyncEngine.State.Serialization?, _ e: Ears) -> CKSyncEngine {
        var c = CKSyncEngine.Configuration(database: CKContainer(identifier: "iCloud.test").privateCloudDatabase, stateSerialization: s, delegate: e)
        c.automaticallySync = false
        return CKSyncEngine(c)
    }
    func testWhatWaitsIsKept() async throws {
        let ears = Ears(), one = engine(nil, ears), zone = CKRecordZone(zoneName: "Notes"), a = CKRecord.ID(recordName: "a", zoneID: zone.zoneID), b = CKRecord.ID(recordName: "b", zoneID: zone.zoneID)
        one.state.add(pendingDatabaseChanges: [.saveZone(zone)])
        one.state.add(pendingRecordZoneChanges: [.saveRecord(a), .saveRecord(b), .saveRecord(a)])
        XCTAssertEqual(one.state.pendingRecordZoneChanges, [.saveRecord(a), .saveRecord(b)])
        one.state.add(pendingRecordZoneChanges: [.deleteRecord(b)])
        XCTAssertEqual(Set(one.state.pendingRecordZoneChanges), [.saveRecord(a), .deleteRecord(b)])
        do { try await one.sendChanges(); XCTFail("nobody is signed in") } catch { XCTAssertTrue(error is CKError) }
        let kept = try XCTUnwrap(ears.lock.withLock { ears.states.last }), text = try JSONEncoder().encode(kept)
        let two = engine(try JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: text), ears)
        XCTAssertEqual(Set(two.state.pendingRecordZoneChanges), [.saveRecord(a), .deleteRecord(b)])
        XCTAssertEqual(two.state.pendingDatabaseChanges, [.saveZone(zone)])
        two.state.remove(pendingRecordZoneChanges: [.saveRecord(a)])
        XCTAssertEqual(two.state.pendingRecordZoneChanges, [.deleteRecord(b)])
    }
    func testABatchLeavesOutWhatIsGone() async {
        let a = CKRecord.ID(recordName: "a"), b = CKRecord.ID(recordName: "b"), c = CKRecord.ID(recordName: "c")
        let batch = await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: [.saveRecord(a), .saveRecord(b), .deleteRecord(c)]) { $0 == a ? CKRecord(recordType: "Note", recordID: $0) : nil }
        XCTAssertEqual(batch?.recordsToSave.map(\.recordID), [a])
        XCTAssertEqual(batch?.recordIDsToDelete, [c])
        let none = await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: []) { _ in nil }
        XCTAssertNil(none)
        XCTAssertFalse(CKSyncEngine.SendChangesOptions.Scope.allExcluding([a.zoneID]).contains(a))
        XCTAssertTrue(CKSyncEngine.SendChangesOptions.Scope.recordIDs([a]).contains(.saveRecord(a)))
    }
    func testARecordIsASequence() {
        let r = CKRecord(recordType: "Note")
        r["title"] = "one"; r["count"] = 3
        XCTAssertEqual(r.map(\.0).sorted(), ["count", "title"])
        XCTAssertEqual(r.first { $0.0 == "title" }?.1 as? String, "one")
    }
    func testAShare() throws {
        let zone = CKRecordZone(zoneName: "Notes"), root = CKRecord(recordType: "Note", recordID: CKRecord.ID(recordName: "root", zoneID: zone.zoneID)), share = CKShare(rootRecord: root)
        share[CKShare.SystemFieldKey.title] = "Ours"
        XCTAssertEqual(share.recordType, CKRecord.SystemType.share)
        XCTAssertEqual(share.recordID.zoneID, zone.zoneID)
        XCTAssertEqual(root.share?.recordID, share.recordID)
        XCTAssertEqual([share.owner.role, .owner], [.owner, share.currentUserParticipant?.role])
        XCTAssertEqual(share.publicPermission, .none)
        XCTAssertNil(share.url)
        XCTAssertEqual(CKShare(recordZoneID: zone.zoneID).recordID.recordName, CKRecordNameZoneWideShare)
        let info = CKUserIdentity.LookupInfo.lookupInfos(withEmails: ["a@example.com"])
        XCTAssertEqual(info.map(\.emailAddress), ["a@example.com"])
        XCTAssertNil(info[0].phoneNumber)
    }
    func testWhatAPushSays() throws {
        let all: [AnyHashable: Any] = ["aps": ["alert": ["body": "New note", "title": "Notes"], "badge": 2, "sound": "ping"], "ck": ["ce": 2, "cid": "iCloud.test", "nid": "N-1", "qry": ["af": ["title": "one"], "dbs": 1, "fo": 1, "rid": "R-1", "sid": "S-1", "zid": "_defaultZone", "zoid": "_defaultOwner"]] as [String: Any]]
        let n = try XCTUnwrap(CKNotification(fromRemoteNotificationDictionary: all))
        XCTAssertEqual(n.notificationType, .query)
        XCTAssertEqual([n.subscriptionID, n.containerIdentifier, n.alertBody, n.title, n.soundName], ["S-1", "iCloud.test", "New note", "Notes", "ping"])
        let q = try XCTUnwrap(n as? CKQueryNotification)
        XCTAssertEqual(q.queryNotificationReason, .recordCreated)
        XCTAssertEqual(q.recordID?.recordName, "R-1")
        XCTAssertEqual(q.recordFields?["title"] as? String, "one")
        XCTAssertEqual(q.databaseScope, .public)
    }
    func testWhatIsKeptInAnArchive() throws {
        let s = CKDatabaseSubscription(subscriptionID: "all"), i = CKSubscription.NotificationInfo(alertBody: "New", shouldBadge: true)
        s.notificationInfo = i
        let back = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: CKDatabaseSubscription.self, from: NSKeyedArchiver.archivedData(withRootObject: s, requiringSecureCoding: true)))
        XCTAssertEqual(back.subscriptionID, "all")
        XCTAssertEqual(back.notificationInfo?.alertBody, "New")
        XCTAssertEqual(back.notificationInfo?.shouldBadge, true)
    }
    @MainActor func testTheSheetThatInvites() async throws {
        final class Hears: NSObject, UICloudSharingControllerDelegate {
            var failed: [any Error] = []
            func cloudSharingController(_ c: UICloudSharingController, failedToSaveShareWithError e: any Error) { failed.append(e) }
            func itemTitle(for c: UICloudSharingController) -> String? { "Notes" }
        }
        let c = UICloudSharingController(share: CKShare(rootRecord: CKRecord(recordType: "Note")), container: CKContainer(identifier: "iCloud.test")), h = Hears()
        c.delegate = h; c.availablePermissions = [.allowPrivate, .allowReadWrite]
        XCTAssertNotNil(c.share)
    }
}
