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
}
