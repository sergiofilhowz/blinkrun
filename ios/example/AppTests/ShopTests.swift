import StoreKit
import StoreKitTest
import SwiftUI
import XCTest

/// Goods out of a `.storekit` file, bought by the app and by the hands of a test.
@MainActor final class ShopTests: XCTestCase {
    private var session: SKTestSession!
    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "Products")
        session.disableDialogs = true
        session.clearTransactions()
    }
    private func held() async -> [String] { var all: [String] = []; for await t in Transaction.currentEntitlements { all.append(t.unsafePayloadValue.productID) }; return all.sorted() }

    func testWhatIsSold() async throws {
        let all = try await Product.products(for: ["shop.coins", "shop.all", "shop.monthly", "shop.nothing"]).sorted { $0.price < $1.price }
        XCTAssertEqual(all.map(\.id), ["shop.coins", "shop.monthly", "shop.all"])
        XCTAssertEqual(all.map(\.type), [.consumable, .autoRenewable, .nonConsumable])
        XCTAssertEqual(all.map(\.displayName), ["Coins", "Monthly", "All of It"])
        XCTAssertEqual(all[0].displayPrice, "$1.99")
        XCTAssertEqual(all[1].subscription?.subscriptionPeriod, .monthly)
        XCTAssertEqual(all[1].subscription?.subscriptionGroupID, "21001")
        XCTAssertNil(all[0].subscription)
    }
    func testWhatIsBoughtIsHeldAndCoinsAreNot() async throws {
        for p in try await Product.products(for: ["shop.coins", "shop.all"]) {
            guard case .success(.verified(let t)) = try await p.purchase() else { return XCTFail("\(p.id) isn't bought") }
            XCTAssertEqual(t.productID, p.id)
            await t.finish()
        }
        let all = await held()
        XCTAssertEqual(all, ["shop.all"])
        XCTAssertEqual(session.allTransactions().count, 2)
    }
    func testASubscriptionEnds() async throws {
        try await session.buyProduct(identifier: "shop.monthly")
        let before = await held(), product = try await Product.products(for: ["shop.monthly"]).first
        XCTAssertEqual(before, ["shop.monthly"])
        let status = try await product?.subscription?.status.first
        XCTAssertEqual(status?.state, .subscribed)
        try session.expireSubscription(productIdentifier: "shop.monthly")
        let after = await held()
        XCTAssertEqual(after, [])
    }
    func testWhatIsGivenBackIsGone() async throws {
        let t = try await session.buyProduct(identifier: "shop.all")
        try session.refundTransaction(identifier: UInt(t.id))
        let after = await held()
        XCTAssertEqual(after, [])
    }
    /// Somebody else has to say yes: until then nothing is held, and the app hears of it once they have.
    func testWhoHasToAsk() async throws {
        final class Ear: NSObject, SKPaymentTransactionObserver {
            var heard: [(String, SKPaymentTransactionState)] = []
            func paymentQueue(_ q: SKPaymentQueue, updatedTransactions all: [SKPaymentTransaction]) { heard += all.map { ($0.payment.productIdentifier, $0.transactionState) }; all.filter { $0.transactionState != .purchasing && $0.transactionState != .deferred }.forEach(q.finishTransaction) }
        }
        let ear = Ear(), good = try await Product.products(for: ["shop.all"]).first
        let all = try XCTUnwrap(good)
        SKPaymentQueue.default().add(ear)
        defer { SKPaymentQueue.default().remove(ear); session.resetToDefaultState() }
        session.askToBuyEnabled = true
        guard case .pending = try await all.purchase() else { return XCTFail("nobody was asked") }
        let wish = try XCTUnwrap(session.allTransactions().first)
        XCTAssertEqual([wish.pendingAskToBuyConfirmation, wish.state == .deferred], [true, true])
        try session.declineAskToBuyTransaction(identifier: wish.identifier)
        XCTAssertEqual(session.allTransactions().count, 0)
        _ = try await all.purchase()
        let none = await held()
        try session.approveAskToBuyTransaction(identifier: try XCTUnwrap(session.allTransactions().first).identifier)
        try await Task.sleep(for: .milliseconds(200))
        let now = await held()
        XCTAssertEqual([none, now], [[], ["shop.all"]])
        XCTAssertEqual(ear.heard.map(\.1), [.purchased])
    }
    func testWhatFails() async throws {
        final class Ear: NSObject, SKPaymentTransactionObserver {
            var errors: [SKError.Code?] = []
            func paymentQueue(_ q: SKPaymentQueue, updatedTransactions all: [SKPaymentTransaction]) { for t in all where t.transactionState == .failed { errors.append((t.error as? SKError)?.code); q.finishTransaction(t) } }
        }
        let ear = Ear(), good = try await Product.products(for: ["shop.coins"]).first
        let coins = try XCTUnwrap(good), pay = SKMutablePayment()
        pay.productIdentifier = "shop.coins"
        SKPaymentQueue.default().add(ear)
        defer { SKPaymentQueue.default().remove(ear); session.resetToDefaultState() }
        session.failTransactionsEnabled = true
        do { _ = try await coins.purchase(); XCTFail("it was bought") } catch { XCTAssertTrue(error is StoreKitError) }
        session.failureError = .paymentNotAllowed
        SKPaymentQueue.default().add(pay)
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(ear.errors, [.paymentNotAllowed])
        XCTAssertEqual(session.allTransactions().count, 0)
    }
    /// A plan is a button of its own where the app wants buttons, and is bought with what the app adds to it.
    @MainActor func testPlansAsButtons() async throws {
        final class Heard { var asked: [String] = [], ended: [String] = [], signedIn = 0 }
        let heard = Heard(), window = UIWindow.ofThePhone()
        defer { window.isHidden = true }
        window.rootViewController = UIHostingController(rootView: SubscriptionStoreView(groupID: "21001") { Text("Plus") }
            .subscriptionStoreControlStyle(.buttons).subscriptionStoreButtonLabel(.price).subscriptionStoreSignInAction { heard.signedIn += 1 }
            .inAppPurchaseOptions { heard.asked.append($0.id); return [.quantity(1)] }
            .onInAppPurchaseCompletion { p, _ in heard.ended.append(p.id) })
        window.makeKeyAndVisible(); window.layoutIfNeeded()
        try await Task.sleep(for: .milliseconds(400))
        func all(_ v: NSObject) -> [NSObject] { v.isAccessibilityElement ? [v] : ((v.accessibilityElements as? [NSObject]) ?? (v as? UIView)?.subviews ?? []).flatMap(all) }
        let said = all(window.rootViewController!.view)
        XCTAssertTrue(said.contains { $0.accessibilityLabel == "Plus" })
        let sale = try XCTUnwrap(said.first { $0.accessibilityLabel?.hasPrefix("$2.99") == true }, "\(said.map { $0.accessibilityLabel ?? "-" })")
        XCTAssertTrue(sale.accessibilityActivate())
        try XCTUnwrap(said.first { $0.accessibilityLabel?.contains("Sign In") == true }).accessibilityActivate()
        try await Task.sleep(for: .milliseconds(600))
        XCTAssertEqual(heard.asked.count, 1); XCTAssertEqual(heard.ended, heard.asked); XCTAssertEqual(heard.signedIn, 1)
    }
    /// As Apple's simulator has them: they stand in receipts, in an app's own files and in what it sends.
    func testWhatIsWrittenForValues() {
        XCTAssertEqual([Product.SubscriptionOffer.OfferType.introductory, .promotional, .winBack].map(\.rawValue), ["IntroOffer", "AdhocOffer", "Winback"])
        XCTAssertEqual([Message.Reason.generic, .priceIncreaseConsent, .billingIssue, .winBackOffer].map(\.rawValue), [1, 2, 4, 5])
        XCTAssertEqual([Product.PromotionInfo.Visibility.appStoreConnectDefault, .visible, .hidden].map(\.rawValue), [0, 1, 2])
        XCTAssertEqual([SKStoreProductParameterITunesItemIdentifier, SKStoreProductParameterProductIdentifier], ["id", "offerName"])
    }
    func testWhatAStateHas() {
        XCTAssertNil(EntitlementTaskState<VerificationResult<StoreKit.Transaction>?>.loading.transaction)
        XCTAssertNil(EntitlementTaskState<VerificationResult<StoreKit.Transaction>?>.success(nil).transaction)
        XCTAssertNotNil(ProductIconPhase.failure(StoreKitError.unknown).error)
        XCTAssertNil(ProductIconPhase.loading.error)
        XCTAssertEqual(SKError.privacyAcknowledgementRequired.rawValue, 9)
    }
    /// What an app shows as it is
    func testWhatAPersonReads() {
        func said(_ e: some LocalizedError) -> [String?] { [e.localizedDescription, e.failureReason, e.recoverySuggestion] }
        XCTAssertEqual(said(StoreKitError.userCancelled), ["Request Canceled", "This request was canceled.", "Try again."])
        XCTAssertEqual(said(StoreKitError.notAvailableInStorefront), ["Item Unavailable", "This item is unavailable in your country or region.", nil])
        XCTAssertEqual(said(StoreKitError.networkError(URLError(.timedOut))), ["The operation couldn’t be completed. (NSURLErrorDomain error -1001.)", nil, nil])
        XCTAssertEqual(said(Product.PurchaseError.invalidQuantity), ["Unable to Complete Purchase", "This quantity is invalid.", "Select a different quantity and try again."])
        XCTAssertEqual(said(Product.PurchaseError.purchaseNotAllowed), ["Unable to Complete Purchase", "Purchases are currently not allowed on this device.", nil])
        XCTAssertEqual([Product.SubscriptionInfo.RenewalState.subscribed, .inGracePeriod, .revoked].map(\.localizedDescription), ["Currently subscribed", "Billing grace period", "Access revoked"])
        XCTAssertEqual([Product.ProductType.nonConsumable, .autoRenewable].map(\.localizedDescription), ["Non-consumable product", "Auto-renewable subscription"])
        XCTAssertEqual([Product.SubscriptionPeriod.Unit.week, .year].map(\.localizedDescription), ["Week", "Year"])
        XCTAssertEqual(Transaction.OfferType.code.localizedDescription, "Offer code")
    }

    private func name<T: Identifiable & Hashable>(_ t: T) -> String where T.ID == String { t.id }
    func testWhatIsComparedAndWrittenDown() async throws {
        let all = try await Product.products(for: ["shop.coins", "shop.monthly"])
        XCTAssertEqual(all.count, 2)
        for p in all { XCTAssertTrue(p.debugDescription.contains(p.id)) }
        let here = await Storefront.current
        XCTAssertEqual(here.map { name($0) }, here?.id)
        XCTAssertEqual(Set([Product.SubscriptionRelationship.upgrade, .upgrade, .current]).count, 2)
        let e: any LocalizedError = StoreKit.Transaction.RefundRequestError.failed
        XCTAssertEqual([e.errorDescription, e.failureReason, e.recoverySuggestion], ["Unable to Request Refund", "Something went wrong.", "Try again."])
        XCTAssertEqual(VerificationResult<String>.unverified("a", .invalidSignature).debugDescription, "\"a\"")
        let options: [Product.PurchaseOption] = [.quantity(2), .simulatesAskToBuyInSandbox(true), .custom(key: "k", value: "v"), .custom(key: "k", value: Data([1, 2])), .onStorefrontChange { _ in true }]
        XCTAssertEqual(options.map(\.debugDescription), ["\"quantity\": 2", "\"simulatesAskToBuyInSandbox\": true", "\"k\": v", "\"k\": AQI=", "\"onStorefrontChange\""])
        XCTAssertEqual(Product.SubscriptionPeriod.everySixMonths.debugDescription, "6 Months")
        let d = try JSONEncoder().encode([Product.PurchaseOption.SubscriptionRenewalBehavior.cancelImmediately])
        XCTAssertEqual(try JSONDecoder().decode([Product.PurchaseOption.SubscriptionRenewalBehavior].self, from: d), [.cancelImmediately])
    }
}
