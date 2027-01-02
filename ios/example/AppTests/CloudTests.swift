import CloudKit
import UIKit
import XCTest

/// iCloud on a phone where nobody is signed in: records are made and filled, and nothing of a person's own can be had.
final class CloudTests: XCTestCase {
    private func code(_ f: () async throws -> Void) async -> CKError.Code? { do { try await f(); return nil } catch { return (error as? CKError)?.code } }

    func testARecordKeepsWhatItIsGiven() throws {
        let zone = CKRecordZone.ID(zoneName: "Trips"), r = CKRecord(recordType: "Trip", recordID: CKRecord.ID(recordName: "one", zoneID: zone)), home = CKRecord(recordType: "Place")
        r["name"] = "Lisbon"
        r["days"] = 4
        r["when"] = Date(timeIntervalSinceReferenceDate: 0)
        r["tags"] = ["sea", "sun"]
        r["home"] = CKRecord.Reference(record: home, action: .deleteSelf)
        XCTAssertEqual(r.allKeys().sorted(), ["days", "home", "name", "tags", "when"])
        XCTAssertEqual(r.changedKeys().count, 5)
        XCTAssertEqual(r["name"] as? String, "Lisbon")
        XCTAssertEqual(r["days"] as? Int, 4)
        XCTAssertEqual(r["days"] as? Double, 4)
        XCTAssertEqual(r["tags"] as? [String], ["sea", "sun"])
        XCTAssertEqual((r["home"] as? CKRecord.Reference)?.recordID, home.recordID)
        r["days"] = nil
        XCTAssertNil(r["days"])
        XCTAssertNil(r.recordChangeTag)
        let typed: String? = r["name"]
        XCTAssertEqual(typed, "Lisbon")
    }
    func testWhoARecordIs() throws {
        let r = CKRecord(recordType: "Trip", recordID: CKRecord.ID(recordName: "one", zoneID: CKRecordZone.ID(zoneName: "Trips"))), c = NSKeyedArchiver(requiringSecureCoding: true)
        r["name"] = "Lisbon"
        r.encodeSystemFields(with: c)
        c.finishEncoding()
        let u = try NSKeyedUnarchiver(forReadingFrom: c.encodedData)
        u.requiresSecureCoding = true
        let again = try XCTUnwrap(CKRecord(coder: u))
        XCTAssertEqual(again.recordID, r.recordID)
        XCTAssertEqual(again.recordType, "Trip")
        XCTAssertNil(again["name"])
        XCTAssertEqual(CKRecord.ID(recordName: "a"), CKRecord.ID(recordName: "a"))
        XCTAssertNotEqual(CKRecord.ID(recordName: "a"), CKRecord.ID(recordName: "b"))
    }
    func testAnErrorIsOneOfCloudKits() {
        let inner = NSError(domain: CKError.errorDomain, code: CKError.Code.zoneBusy.rawValue), e = NSError(domain: CKErrorDomain, code: 2, userInfo: [CKPartialErrorsByItemIDKey: ["a": inner] as [AnyHashable: any Error]])
        XCTAssertEqual((e as? CKError)?.code, .partialFailure)
        XCTAssertEqual((e as? CKError)?.partialErrorsByItemID?["a"].flatMap { ($0 as? CKError)?.code }, .zoneBusy)
        XCTAssertNil(NSError(domain: "other", code: 2) as? CKError)
        do { throw CKError(.unknownItem) } catch CKError.unknownItem {} catch { XCTFail("\(error)") }
    }
    /// It stands in an app's own log, where somebody reads it; the addresses are another each time.
    func testWhatTheyAreCalledInALog() {
        func said(_ x: Any) -> String { "\(x)".replacingOccurrences(of: "0x[0-9a-f]+", with: "0x-", options: .regularExpression) }
        let z = CKRecordZone.ID(zoneName: "z", ownerName: "o"), i = CKRecord.ID(recordName: "r", zoneID: z), r = CKRecord(recordType: "Trip", recordID: i)
        XCTAssertEqual(said(i), "<CKRecordID: 0x-; recordName=r, zoneID=z:o>")
        XCTAssertEqual(said(CKRecordZone(zoneID: z)), "<CKRecordZone: 0x-; zoneID=z:o, capabilities=(none), encryptionScope=per-record, share=<null>>")
        XCTAssertEqual(said(CKRecord.Reference(recordID: i, action: .none)), "<CKReference: 0x-; recordID=<CKRecordID: 0x-; recordName=r, zoneID=z:o>>")
        XCTAssertEqual(said(CKQuery(recordType: "Trip", predicate: NSPredicate(format: "a == 1"))), "<CKQuery: 0x-; recordType=Trip, predicate=a == 1>")
        XCTAssertEqual(said(CKDatabaseSubscription(subscriptionID: "d")), "<CKDatabaseSubscription: 0x-; ; Database Subscription: recordType=(null), subscriptionID=d>")
        XCTAssertEqual(said(CKError(.partialFailure)), "Error Domain=CKErrorDomain Code=2 \"(null)\"")
        r["list"] = ["a", "b"]; r.encryptedValues["secret"] = "x"
        XCTAssertEqual(said(r), "<CKRecord: 0x->")
        XCTAssertTrue(r.debugDescription.hasSuffix("\tmodificationDate -> (null)\n\tlist (modified) -> [\"a\", \"b\"]\n\tsecret (modified) (encrypted) -> \"x\"\n}"), r.debugDescription)
        let o = CKModifyRecordsOperation(recordsToSave: [r], recordIDsToDelete: nil)
        XCTAssertEqual(said(o).replacingOccurrences(of: o.operationID, with: "-"), "<CKModifyRecordsOperation: 0x-; queuePriority=Normal (default), operationID=-, resolvedConfig={ timeoutForRequest=60, discretionary=Infers Disc }, qos=Default (default)>")
        XCTAssertEqual(o.operationID.count, 16)
        XCTAssertEqual(CKSyncEngine.FetchChangesOptions(scope: .zoneIDs([z])).operationGroup.name, "CKSyncEngine-FetchChanges-SpecificZones-Manual")
        XCTAssertTrue(CKSyncEngine.SendChangesOptions().description.hasPrefix("<SendChangesOptions scope=all group=CKSyncEngine-SendChanges-Manual groupID="))
        XCTAssertTrue(said(CKShare(recordZoneID: z)).hasPrefix("<CKShare: 0x-; recordType=cloudkit.share, recordID=cloudkit.zoneshare:(z:o), rootRecordID=<null>, publicPermission=none,"))
    }

    private func name<T: Hashable>(_: T.Type) -> String { "\(T.self)" }
    func testWhatIsCopiedAndCompared() throws {
        XCTAssertEqual([name(CKDatabase.DatabaseChange.Modification.self), name(CKDatabase.RecordZoneChange.Modification.self)], ["Modification", "Modification"])
        XCTAssertEqual([name(CKDatabase.DatabaseChange.Deletion.self), name(CKDatabase.RecordZoneChange.Deletion.self)], ["Deletion", "Deletion"])
        let me = CKRecord.ID(recordName: "me"), you = CKRecord.ID(recordName: "you")
        XCTAssertTrue(CKSyncEngine.Event.AccountChange.ChangeType.signIn(currentUser: me) == .signIn(currentUser: me))
        XCTAssertFalse(CKSyncEngine.Event.AccountChange.ChangeType.signIn(currentUser: me) == .signOut(previousUser: you))

        let g = CKOperationGroup()
        (g.name, g.quantity) = ("g", 3)
        let c = try XCTUnwrap(g.copy() as? CKOperationGroup)
        XCTAssertEqual([c.name, c.operationGroupID], ["g", g.operationGroupID])
        XCTAssertEqual(c.quantity, 3)

        let z = CKFetchRecordZoneChangesOperation.ZoneConfiguration(previousServerChangeToken: nil, resultsLimit: 5, desiredKeys: ["a", "b"])
        let d = try NSKeyedArchiver.archivedData(withRootObject: z, requiringSecureCoding: true)
        let back = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: CKFetchRecordZoneChangesOperation.ZoneConfiguration.self, from: d))
        XCTAssertEqual(back.resultsLimit, 5)
        XCTAssertEqual(back.desiredKeys, ["a", "b"])
    }
    /// A window's delegate that is told of an invitation compiles as it stands; nobody is invited without an account.
    @MainActor func testAWindowIsToldOfAnInvitation() {
        final class Scene: NSObject, UIWindowSceneDelegate {
            var told: [String] = []
            func scene(_ s: UIScene, willConnectTo: UISceneSession, options: UIScene.ConnectionOptions) { told.append(options.cloudKitShareMetadata == nil ? "nobody" : "somebody") }
            func windowScene(_ s: UIWindowScene, userDidAcceptCloudKitShareWith m: CKShare.Metadata) { told.append("accepted") }
        }
        XCTAssertEqual(Scene().told, [])
    }
}
