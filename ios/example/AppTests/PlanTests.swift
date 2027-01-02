import CryptoKit
import StoreKit
import StoreKitTest
import SwiftUI
import XCTest

/// Plans that somebody chooses one of: in the styles of Apple's and of an app's own, with offers, and what the papers of a purchase say.
@MainActor final class PlanTests: XCTestCase {
    private var session: SKTestSession!
    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "Plans")
        session.disableDialogs = true
        session.clearTransactions()
    }
    private func product(_ id: String) async throws -> Product { let all = try await Product.products(for: [id]); return try XCTUnwrap(all.first) }
    private func bought(_ id: String, _ options: Set<Product.PurchaseOption> = []) async throws -> VerificationResult<StoreKit.Transaction> {
        guard case .success(let t) = try await product(id).purchase(options: options) else { throw StoreKitError.unknown }
        return t
    }
    private func back(_ s: Substring) -> Data { let t = s.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/"); return Data(base64Encoded: t + String(repeating: "=", count: (4 - t.count % 4) % 4))! }

    func testAPaperIsSigned() async throws {
        let paper = try await bought("plans.all"), t = try paper.payloadValue, parts = paper.jwsRepresentation.split(separator: ".")
        XCTAssertEqual(parts.count, 3)
        let head = try XCTUnwrap(try JSONSerialization.jsonObject(with: back(parts[0])) as? [String: Any]), body = try XCTUnwrap(try JSONSerialization.jsonObject(with: back(parts[1])) as? [String: Any])
        XCTAssertEqual(head["alg"] as? String, "ES256")
        XCTAssertEqual([body["productId"] as? String, body["type"] as? String, body["environment"] as? String, body["inAppOwnershipType"] as? String], ["plans.all", "Non-Consumable", "Xcode", "PURCHASED"])
        XCTAssertEqual(body["quantity"] as? Int, 1)
        XCTAssertEqual([paper.headerData, paper.payloadData, paper.signatureData], [back(parts[0]), back(parts[1]), back(parts[2])])
        XCTAssertEqual(paper.signedData, Data((parts[0] + "." + parts[1]).utf8))
        XCTAssertEqual(paper.signature.rawRepresentation, paper.signatureData)
        // As Apple says that an app should look whether the paper is for this phone
        if let phone = AppStore.deviceVerificationID {
            let own = SHA384.hash(data: Data((t.deviceVerificationNonce.uuidString.lowercased() + phone.uuidString.lowercased()).utf8))
            XCTAssertEqual(Data(own), t.deviceVerification)
        }
        let app = try await AppTransaction.shared.payloadValue
        XCTAssertEqual(t.appTransactionID, app.appTransactionID)
    }
    func testWhoIsNewBeginsForNothing() async throws {
        let p = try await product("plans.monthly"), first = await p.subscription!.isEligibleForIntroOffer
        XCTAssertTrue(first)
        let t = try await bought("plans.monthly").payloadValue, end = try XCTUnwrap(t.expirationDate)
        XCTAssertEqual(t.offer?.type, .introductory)
        XCTAssertEqual(t.offer?.paymentMode, .freeTrial)
        XCTAssertEqual(t.price, 0)
        XCTAssertEqual(end.timeIntervalSince(t.purchaseDate), 7 * 86400, accuracy: 7201)
        let second = await p.subscription!.isEligibleForIntroOffer
        XCTAssertFalse(second)
        let info = try await p.subscription!.status.first?.renewalInfo.payloadValue
        XCTAssertEqual(info?.renewalPrice, 2.99)
        XCTAssertEqual(info?.priceIncreaseStatus, .noIncreasePending)
    }
    func testAPeriodInWords() async throws {
        let p = try await product("plans.monthly"), period = p.subscription!.subscriptionPeriod, d = Date(timeIntervalSince1970: 1_770_000_000)
        XCTAssertEqual(period.dateRange(referenceDate: d).upperBound, Calendar(identifier: .gregorian).date(byAdding: .month, value: 1, to: d))
        XCTAssertEqual(period.formatted(p.subscriptionPeriodFormatStyle, referenceDate: d), "1 month")
        XCTAssertEqual(period.unit.formatted(p.subscriptionPeriodUnitFormatStyle), "month")
    }
    func testTheOrderOfWhatIsShown() async throws {
        try await Product.PromotionInfo.updateProductOrder(byID: ["plans.yearly", "plans.all"])
        try await Product.PromotionInfo.updateProductVisibility(.hidden, for: "plans.all")
        let now = try await Product.PromotionInfo.currentOrder
        XCTAssertEqual(now.map(\.productID), ["plans.yearly", "plans.all"])
        XCTAssertEqual(now.map(\.visibility), [.appStoreConnectDefault, .hidden])
        try await Product.PromotionInfo.updateProductOrder(byID: [])
        let none = try await Product.PromotionInfo.currentOrder
        XCTAssertEqual(none.count, 0)
    }
    func testNobodyIsToldOfAnAd() async throws {
        let ad = SKAdImpression(sourceAppStoreItemIdentifier: 0, advertisedAppStoreItemIdentifier: 0, adNetworkIdentifier: "", adCampaignIdentifier: 0, adImpressionIdentifier: "", timestamp: 0, signature: "", version: "")
        do { try await SKAdNetwork.startImpression(ad); XCTFail("an ad without a name") } catch { XCTAssertEqual((error as? SKANError)?.code, .impressionMissingRequiredValue) }
        do { try await SKAdNetwork.updatePostbackConversionValue(64); XCTFail("more than there is room for") } catch { XCTAssertEqual((error as NSError).domain, SKANErrorDomain) }
        let may = await ExternalPurchaseCustomLink.isEligible
        XCTAssertFalse(may)
    }

    // MARK: Looked at

    private func shown(_ v: some View) -> UIWindow {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        w.rootViewController = UIHostingController(rootView: v)
        w.makeKeyAndVisible(); w.layoutIfNeeded()
        return w
    }
    private func all(_ v: NSObject) -> [NSObject] { v.isAccessibilityElement ? [v] : ((v.accessibilityElements as? [NSObject]) ?? (v as? UIView)?.subviews ?? []).flatMap(all) }
    private func said(_ w: UIWindow) -> [String] { all(w.rootViewController!.view).compactMap(\.accessibilityLabel) }
    private func press(_ w: UIWindow, _ name: String) async throws { let it = try XCTUnwrap(all(w.rootViewController!.view).first { $0.accessibilityLabel?.contains(name) == true }, "\(name) isn't in \(said(w))"); _ = it.accessibilityActivate(); try await Task.sleep(for: .milliseconds(500)) }

    private struct Own: SubscriptionStoreControlStyle {
        func makeBody(configuration: Configuration) -> some View {
            SubscriptionPicker(configuration) { o in HStack { Text(verbatim: "plan \(o.displayName)"); Text(verbatim: o.isSelected ? "on" : "off"); Text(verbatim: "level \(o.groupLevel ?? 0)") } } confirmation: { o in
                Button { o.subscribe() } label: { Text(verbatim: "take \(o.id)") }
            }
        }
    }
    func testAnAppsOwnStyle() async throws {
        final class Heard { var ended: [String] = [] }
        let heard = Heard()
        let w = shown(SubscriptionStoreView(groupID: "22001") { Text(verbatim: "Come in") }.subscriptionStoreControlStyle(Own()).onInAppPurchaseCompletion { p, r in if case .success(.success) = r { heard.ended.append(p.id) } })
        try await Task.sleep(for: .milliseconds(700))
        let first = said(w).joined(separator: "|")
        XCTAssertTrue(first.contains("Come in"), first)
        XCTAssertTrue(first.contains("take plans.family"), first)
        try await press(w, "plan Yearly")
        try await press(w, "take plans.yearly")
        XCTAssertEqual(heard.ended, ["plans.yearly"])
    }
    func testGroupsOfPlans() async throws {
        let w = shown(SubscriptionStoreView(groupID: "22001") {
            SubscriptionPeriodGroupSet { p in Text(verbatim: "for \(p?.unit == .year ? "a year" : "a month")") }
        }.subscriptionStoreControlStyle(.buttons).subscriptionStoreButtonLabel(.displayName))
        try await Task.sleep(for: .milliseconds(700))
        let first = said(w)
        XCTAssertTrue(first.contains("for a month"), "\(first)")
        XCTAssertTrue(first.contains("Family") && first.contains("Monthly"), "\(first)")
        XCTAssertFalse(first.contains("for a year"), "\(first)")
        let two = shown(SubscriptionStoreView(groupID: "22001") {
            SubscriptionOptionSection("Alone") { $0.id != "plans.family" }
            SubscriptionOptionGroup("Together") { $0.id == "plans.family" }
        }.subscriptionStoreControlStyle(.buttons).subscriptionStoreButtonLabel(.displayName).subscriptionStoreOptionGroupStyle(.links))
        try await Task.sleep(for: .milliseconds(700))
        let second = said(two)
        XCTAssertTrue(second.contains("Alone") && second.contains("Together") && second.contains("Yearly"), "\(second)")
        XCTAssertFalse(second.contains("Family"), "\(second)")
    }
    func testOnePlanThatIsOffered() async throws {
        try await session.buyProduct(identifier: "plans.monthly")
        let w = shown(SubscriptionOfferView(groupID: "22001", visibleRelationship: .upgrade))
        try await Task.sleep(for: .milliseconds(700))
        let now = said(w)
        XCTAssertTrue(now.contains { $0.contains("Family") }, "\(now)")
    }
}
