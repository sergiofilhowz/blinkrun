import CloudKit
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
}
