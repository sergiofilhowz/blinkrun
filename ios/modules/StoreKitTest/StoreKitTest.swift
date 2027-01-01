import Foundation
@_spi(Modules) @_exported import StoreKit

// A shop for a test: its goods out of a `.storekit` file, nothing sold in it at first, and hands that do what only time and people do.

public let SKTestErrorDomain = "SKTestErrorDomain"
public final class SKTestTransaction: NSObject, @unchecked Sendable {
    public let identifier: UInt, originalTransactionIdentifier: UInt, productIdentifier: String, purchaseDate: Date, expirationDate: Date?, cancelDate: Date?, autoRenewingEnabled: Bool, pendingAskToBuyConfirmation = false, hasPurchaseIssue = false, state = SKPaymentTransactionState.purchased
    init(_ s: Sale) { (identifier, originalTransactionIdentifier, productIdentifier, purchaseDate, expirationDate, cancelDate, autoRenewingEnabled) = (UInt(s.id), UInt(s.original), s.product, s.bought, s.ends(), s.revoked, s.period != nil && s.renews && s.over == nil) }
}
open class SKTestSession: NSObject, @unchecked Sendable {
    public enum TimeRate: Int, Sendable { case realTime, oneSecondIsOneHour, oneSecondIsOneDay, oneSecondIsOneWeek, oneSecondIsOneMonth, monthlyRenewalEveryThirtySeconds, monthlyRenewalEveryMinute, monthlyRenewalEveryFiveMinutes, monthlyRenewalEveryFifteenMinutes, monthlyRenewalEveryThirtyMinutes, monthlyRenewalEveryHour }
    public convenience init(configurationFileNamed n: String) throws {
        for b in Bundle.allBundles + Bundle.allFrameworks { if let u = b.url(forResource: n, withExtension: "storekit") { try self.init(contentsOf: u); return } }
        throw CocoaError(.fileNoSuchFile)
    }
    public init(contentsOf u: URL) throws { try Shop.here.open(Data(contentsOf: u)) }
    open var disableDialogs = false, locale = Locale.current, storefront = "USA", interruptedPurchasesEnabled = false, billingGracePeriodIsEnabled = false, shouldEnterBillingRetryOnRenewal = false, failureError = SKError.Code.unknown
    /// Time goes here as it goes: what ends is ended by hand, with `expireSubscription`.
    open var timeRate = TimeRate.realTime { didSet { if timeRate != .realTime { _noted("StoreKitTest: time in the shop goes no faster; expireSubscription(productIdentifier:) ends a subscription") } } }
    open var askToBuyEnabled: Bool { get { Shop.here.asks } set { Shop.here.asks = newValue } }
    open var failTransactionsEnabled: Bool { get { Shop.here.fails } set { Shop.here.fails = newValue } }
    open func resetToDefaultState() { (disableDialogs, Shop.here.fails, Shop.here.asks) = (false, false, false) }
    open func clearTransactions() { Shop.here.forget() }
    open func allTransactions() -> [SKTestTransaction] { Shop.here.all.map(SKTestTransaction.init) }
    private func good(_ id: String) throws -> Product { guard let p = Shop.here.goods.first(where: { $0.id == id }) else { throw StoreKitError.notAvailableInStorefront }; return p }
    private func last(_ id: String) throws -> Sale { guard let s = Shop.here.all.last(where: { $0.product == id && $0.period != nil && $0.over == nil }) else { throw StoreKitError.unknown }; return s }
    /// As if it were bought somewhere else: the app hears of it.
    open func buyProduct(productIdentifier id: String) throws { Shop.here.tell(Shop.here.sells(try good(id))) }
    @discardableResult open func buyProduct(identifier id: String, options: Set<Product.PurchaseOption> = []) async throws -> Transaction { let s = Shop.here.sells(try good(id)); Shop.here.tell(s); guard let t = await Transaction.latest(for: id) else { throw StoreKitError.unknown }; return t.unsafePayloadValue }
    open func expireSubscription(productIdentifier id: String) throws { let s = try last(id); Shop.here.change(s.id) { ($0.over, $0.renews) = (Date(), false) } }
    open func forceRenewalOfSubscription(productIdentifier id: String) throws { let s = try last(id); Shop.here.change(s.id) { ($0.renews, $0.over) = (false, Date()) }; Shop.here.tell(Shop.here.sells(try good(id))) }
    private func known(_ id: UInt) throws -> Sale { guard let s = Shop.here.all.first(where: { $0.id == UInt64(id) }) else { throw StoreKitError.unknown }; return s }
    open func refundTransaction(identifier id: UInt) throws { let s = try known(id); Shop.here.change(s.id) { $0.revoked = Date() }; if let now = Shop.here.all.first(where: { $0.id == s.id }) { Shop.here.tell(now) } }
    open func deleteTransaction(identifier id: UInt) throws { Shop.here.drop(try known(id).id) }
    open func disableAutoRenewForTransaction(identifier id: UInt) throws { let s = try known(id); Shop.here.change(s.id) { $0.renews = false } }
    open func enableAutoRenewForTransaction(identifier id: UInt) throws { let s = try known(id); Shop.here.change(s.id) { $0.renews = true } }
    open func approveAskToBuyTransaction(identifier id: UInt) throws { unready("a purchase that somebody else has to allow (SKTestSession.approveAskToBuyTransaction)") }
    open func declineAskToBuyTransaction(identifier id: UInt) throws { unready("a purchase that somebody else has to allow (SKTestSession.declineAskToBuyTransaction)") }
}
