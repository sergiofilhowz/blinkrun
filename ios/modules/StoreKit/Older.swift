import Foundation
@_spi(Modules) import UIKit

// StoreKit as it was before Swift had its own: requests and a queue that tell a delegate and observers.

public let SKErrorDomain = "SKErrorDomain"
public struct SKError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("SKError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = SKError; case unknown, clientInvalid, paymentCancelled, paymentInvalid, paymentNotAllowed, storeProductNotAvailable, cloudServicePermissionDenied, cloudServiceNetworkConnectionFailed, cloudServiceRevoked, privacyAcknowledgementRequired, unauthorizedRequestData, invalidOfferIdentifier, invalidSignature, missingOfferParams, invalidOfferPrice, overlayCancelled, overlayInvalidConfiguration, overlayTimeout, ineligibleForOffer, unsupportedPlatform, overlayPresentedInBackgroundScene, paymentMethodBindingConfigurationRequired }
    public static var errorDomain: String { SKErrorDomain }
    public static let unknown = Code.unknown, clientInvalid = Code.clientInvalid, paymentCancelled = Code.paymentCancelled, paymentInvalid = Code.paymentInvalid, paymentNotAllowed = Code.paymentNotAllowed, storeProductNotAvailable = Code.storeProductNotAvailable, cloudServicePermissionDenied = Code.cloudServicePermissionDenied, cloudServiceNetworkConnectionFailed = Code.cloudServiceNetworkConnectionFailed, cloudServiceRevoked = Code.cloudServiceRevoked, privacyAcknowledgementRequired = Code.privacyAcknowledgementRequired, unauthorizedRequestData = Code.unauthorizedRequestData, invalidOfferIdentifier = Code.invalidOfferIdentifier, invalidSignature = Code.invalidSignature, missingOfferParams = Code.missingOfferParams, invalidOfferPrice = Code.invalidOfferPrice, overlayCancelled = Code.overlayCancelled, overlayInvalidConfiguration = Code.overlayInvalidConfiguration, overlayTimeout = Code.overlayTimeout, ineligibleForOffer = Code.ineligibleForOffer, unsupportedPlatform = Code.unsupportedPlatform, overlayPresentedInBackgroundScene = Code.overlayPresentedInBackgroundScene, paymentMethodBindingConfigurationRequired = Code.paymentMethodBindingConfigurationRequired
}
open class SKProductSubscriptionPeriod: NSObject, @unchecked Sendable { public let numberOfUnits: Int, unit: SKProduct.PeriodUnit; init(_ p: Product.SubscriptionPeriod) { (numberOfUnits, unit) = (p.value, p.unit == .day ? .day : p.unit == .week ? .week : p.unit == .month ? .month : .year) } }
open class SKProductDiscount: NSObject, @unchecked Sendable {
    @_foreign public enum PaymentMode: UInt, Sendable { case payAsYouGo, payUpFront, freeTrial }
    @_foreign public enum `Type`: UInt, Sendable { case introductory, subscription }
    public let price: NSDecimalNumber, priceLocale: Locale, identifier: String?, subscriptionPeriod: SKProductSubscriptionPeriod, numberOfPeriods: Int, paymentMode: PaymentMode, type: Type
    init(_ o: Product.SubscriptionOffer) { (price, priceLocale, identifier, subscriptionPeriod, numberOfPeriods, paymentMode, type) = (NSDecimalNumber(decimal: o.price), SKProduct.place, o.id, SKProductSubscriptionPeriod(o.period), o.periodCount, o.paymentMode == .freeTrial ? .freeTrial : o.paymentMode == .payUpFront ? .payUpFront : .payAsYouGo, o.type == .introductory ? .introductory : .subscription) }
}
open class SKProduct: NSObject, @unchecked Sendable {
    @_foreign public enum PeriodUnit: UInt, Sendable { case day, week, month, year }
    static var place: Locale { Locale(identifier: Locale.current.identifier.contains("_US") ? Locale.current.identifier : "en_US@currency=USD") }
    public let localizedDescription: String, localizedTitle: String, price: NSDecimalNumber, priceLocale: Locale, productIdentifier: String, isFamilyShareable: Bool, subscriptionPeriod: SKProductSubscriptionPeriod?, introductoryPrice: SKProductDiscount?, discounts: [SKProductDiscount], subscriptionGroupIdentifier: String?
    public override init() { (localizedDescription, localizedTitle, price, priceLocale, productIdentifier, isFamilyShareable, subscriptionPeriod, introductoryPrice, discounts, subscriptionGroupIdentifier) = ("", "", 0, Self.place, "", false, nil, nil, [], nil) }
    init(_ p: Product) { (localizedDescription, localizedTitle, price, priceLocale, productIdentifier, isFamilyShareable, subscriptionPeriod, introductoryPrice, discounts, subscriptionGroupIdentifier) = (p.description, p.displayName, NSDecimalNumber(decimal: p.price), Self.place, p.id, p.isFamilyShareable, p.subscription.map { SKProductSubscriptionPeriod($0.subscriptionPeriod) }, p.subscription?.introductoryOffer.map { SKProductDiscount($0) }, p.subscription?.promotionalOffers.map { SKProductDiscount($0) } ?? [], p.subscription?.subscriptionGroupID) }
    // Apple keeps no files for anybody any more.
    open var isDownloadable: Bool { false }
    open var downloadable: Bool { false }
    open var contentVersion: String { "" }
    open var contentLengths: [NSNumber] { [] }
    open var downloadContentVersion: String { "" }
    open var downloadContentLengths: [NSNumber] { [] }
}
@objc public protocol SKRequestDelegate: NSObjectProtocol { @objc optional func requestDidFinish(_ request: SKRequest); @objc optional func request(_ request: SKRequest, didFailWithError error: any Error) }
@objc public protocol SKProductsRequestDelegate: SKRequestDelegate { func productsRequest(_ request: SKProductsRequest, didReceive response: SKProductsResponse) }
open class SKRequest: NSObject, @unchecked Sendable { public override init() {}; open weak var delegate: (any SKRequestDelegate)?; open func start() { DispatchQueue.main.async { self.delegate?.requestDidFinish?(self) } }; open func cancel() {} }
public final class SKProductsResponse: NSObject, @unchecked Sendable { public let products: [SKProduct], invalidProductIdentifiers: [String]; init(_ p: [SKProduct], _ i: [String]) { (products, invalidProductIdentifiers) = (p, i) } }
open class SKProductsRequest: SKRequest, @unchecked Sendable {
    private let ids: Set<String>
    private var isOff = false
    public init(productIdentifiers: Set<String>) { ids = productIdentifiers; super.init() }
    open override func cancel() { isOff = true }
    open override func start() {
        if Shop.here.file == nil { _noted("StoreKit has nothing to sell: the app's scheme names no .storekit file") }
        let found = Shop.here.goods.filter { ids.contains($0.id) }.map { SKProduct($0) }, none = ids.subtracting(found.map(\.productIdentifier)).sorted()
        DispatchQueue.main.async { guard !self.isOff else { return }; (self.delegate as? any SKProductsRequestDelegate)?.productsRequest(self, didReceive: SKProductsResponse(found, none)); self.delegate?.requestDidFinish?(self) }
    }
}
open class SKReceiptRefreshRequest: SKRequest, @unchecked Sendable { public let receiptProperties: [String: Any]?; public init(receiptProperties p: [String: Any]? = nil) { receiptProperties = p; super.init() } }
public let SKReceiptPropertyIsExpired = "expired", SKReceiptPropertyIsRevoked = "revoked", SKReceiptPropertyIsVolumePurchase = "vpp"
/// The system starts the app again after it has asked for a new receipt.
public func SKTerminateForInvalidReceipt() -> Never { exit(173) }
/// An offer that the app's server has signed
open class SKPaymentDiscount: NSObject, @unchecked Sendable {
    public let identifier: String, keyIdentifier: String, nonce: UUID, signature: String, timestamp: NSNumber
    public init(identifier i: String, keyIdentifier k: String, nonce n: UUID, signature s: String, timestamp t: NSNumber) { (identifier, keyIdentifier, nonce, signature, timestamp) = (i, k, n, s, t) }
}
open class SKPayment: NSObject, NSCopying, @unchecked Sendable {
    fileprivate(set) var id = ""
    public internal(set) var applicationUsername: String?, quantity = 1, simulatesAskToBuyInSandbox = false, paymentDiscount: SKPaymentDiscount?, requestData: Data?
    public override init() {}
    public convenience init(product: SKProduct) { self.init(); id = product.productIdentifier }
    open var productIdentifier: String { id }
    open func copy(with: NSZone? = nil) -> Any { self }
}
open class SKMutablePayment: SKPayment, @unchecked Sendable {
    public override init() { super.init() }
    public convenience init(product: SKProduct) { self.init(); id = product.productIdentifier }
    open override var productIdentifier: String { get { id } set { id = newValue } }
    open override var quantity: Int { get { super.quantity } set { super.quantity = newValue } }
    open override var applicationUsername: String? { get { super.applicationUsername } set { super.applicationUsername = newValue } }
    open override var simulatesAskToBuyInSandbox: Bool { get { super.simulatesAskToBuyInSandbox } set { super.simulatesAskToBuyInSandbox = newValue } }
    open override var paymentDiscount: SKPaymentDiscount? { get { super.paymentDiscount } set { super.paymentDiscount = newValue } }
    open override var requestData: Data? { get { super.requestData } set { super.requestData = newValue } }
}
@_foreign public enum SKPaymentTransactionState: Int, Sendable { case purchasing, purchased, failed, restored, deferred }
open class SKPaymentTransaction: NSObject, @unchecked Sendable {
    public let payment: SKPayment
    public internal(set) var transactionState: SKPaymentTransactionState, error: (any Error)?, transactionIdentifier: String?, transactionDate: Date?, original: SKPaymentTransaction?
    open var downloads: [SKDownload] { [] }
    init(_ p: SKPayment, _ s: SKPaymentTransactionState) { (payment, transactionState) = (p, s) }
}
/// A file that Apple keeps for what was bought: there are none any more.
@_foreign public enum SKDownloadState: Int, Sendable { case waiting, active, paused, finished, failed, cancelled }
public let SKDownloadTimeRemainingUnknown: TimeInterval = -1
open class SKDownload: NSObject, @unchecked Sendable {
    public let transaction: SKPaymentTransaction
    init(_ t: SKPaymentTransaction) { transaction = t }
    open var state: SKDownloadState { .failed }
    open var downloadState: SKDownloadState { .failed }
    open var contentLength: Int64 { 0 }
    open var expectedContentLength: Int64 { 0 }
    open var contentIdentifier: String { transaction.payment.productIdentifier }
    open var contentVersion: String { "" }
    open var contentURL: URL? { nil }
    open var error: (any Error)? { nil }
    open var progress: Float { 0 }
    open var timeRemaining: TimeInterval { SKDownloadTimeRemainingUnknown }
    open class func contentURL(forProductID: String) -> URL? { nil }
    open class func deleteContent(forProductID: String) {}
}
@objc public protocol SKPaymentQueueDelegate: NSObjectProtocol {
    @objc optional func paymentQueue(_ queue: SKPaymentQueue, shouldContinue transaction: SKPaymentTransaction, in newStorefront: SKStorefront) -> Bool
    @objc optional func paymentQueueShouldShowPriceConsent(_ queue: SKPaymentQueue) -> Bool
}
@objc public protocol SKPaymentTransactionObserver: NSObjectProtocol {
    func paymentQueue(_ queue: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction])
    @objc optional func paymentQueue(_ queue: SKPaymentQueue, removedTransactions transactions: [SKPaymentTransaction])
    @objc optional func paymentQueue(_ queue: SKPaymentQueue, restoreCompletedTransactionsFailedWithError error: any Error)
    @objc optional func paymentQueueRestoreCompletedTransactionsFinished(_ queue: SKPaymentQueue)
    @objc optional func paymentQueue(_ queue: SKPaymentQueue, shouldAddStorePayment payment: SKPayment, for product: SKProduct) -> Bool
    @objc optional func paymentQueue(_ queue: SKPaymentQueue, updatedDownloads downloads: [SKDownload])
    @objc optional func paymentQueue(_ queue: SKPaymentQueue, didRevokeEntitlementsForProductIdentifiers productIdentifiers: [String])
    @objc optional func paymentQueueDidChangeStorefront(_ queue: SKPaymentQueue)
}
open class SKPaymentQueue: NSObject, @unchecked Sendable {
    private static let one = SKPaymentQueue()
    open class func `default`() -> SKPaymentQueue { one }
    open class func canMakePayments() -> Bool { true }
    /// Who is asked when the country changes or a price goes up, which never happens here
    open weak var delegate: (any SKPaymentQueueDelegate)?
    open func showPriceConsentIfNeeded() {}
    open func start(_: [SKDownload]) {}
    open func pause(_: [SKDownload]) {}
    open func resume(_: [SKDownload]) {}
    open func cancel(_: [SKDownload]) {}
    private struct Ear { weak var value: (any SKPaymentTransactionObserver)? }
    private var ears: [Ear] = []
    open private(set) var transactions: [SKPaymentTransaction] = []
    open var transactionObservers: [any SKPaymentTransactionObserver] { ears.compactMap(\.value) }
    open var storefront: SKStorefront? { SKStorefront() }
    open func add(_ o: any SKPaymentTransactionObserver) {
        if !ears.contains(where: { $0.value === o }) { ears.append(Ear(value: o)) }
        guard !hears else { return }
        hears = true
        // What is bought elsewhere, or allowed by who was asked
        Shop.here.ears[UUID()] = { s in DispatchQueue.main.async { self.came(s) } }
    }
    private var hears = false
    private func came(_ s: Sale) {
        let waiting = transactions.first { $0.transactionState == .deferred && $0.payment.productIdentifier == s.product }, p = SKMutablePayment()
        p.productIdentifier = s.product
        let t = waiting ?? SKPaymentTransaction(p, .purchased)
        (t.transactionState, t.transactionIdentifier, t.transactionDate) = (s.revoked == nil ? .purchased : .failed, "\(s.id)", s.bought)
        guard s.revoked == nil else { return transactionObservers.forEach { $0.paymentQueue?(self, didRevokeEntitlementsForProductIdentifiers: [s.product]) } }
        if waiting == nil { transactions.append(t) }
        tell([t])
    }
    open func remove(_ o: any SKPaymentTransactionObserver) { ears.removeAll { $0.value === o || $0.value == nil } }
    private func tell(_ all: [SKPaymentTransaction]) { transactionObservers.forEach { $0.paymentQueue(self, updatedTransactions: all) } }
    open func add(_ p: SKPayment) {
        let t = SKPaymentTransaction(p, .purchasing)
        transactions.append(t)
        DispatchQueue.main.async {
            self.tell([t])
            DispatchQueue.main.async {
                if Shop.here.fails { (t.transactionState, t.error) = (.failed, Shop.here.failure) }
                else if p.quantity < 1 || p.quantity > 10 { (t.transactionState, t.error) = (.failed, SKError(.paymentInvalid)) }
                else if let good = Shop.here.goods.first(where: { $0.id == p.productIdentifier }) {
                    let wanted = p.paymentDiscount.map { d in good.subscription?.promotionalOffers.first { $0.id == d.identifier } } ?? good.subscription.flatMap { Shop.here.first($0) ? $0.introductoryOffer : nil }
                    if p.paymentDiscount != nil, wanted == nil { (t.transactionState, t.error) = (.failed, SKError(.invalidOfferIdentifier)); return self.tell([t]) }
                    // Who waits for somebody's yes hears of it again only then.
                    guard !Shop.here.asks, !p.simulatesAskToBuyInSandbox else {
                        Shop.here.wish(good, many: p.quantity, token: p.applicationUsername.flatMap { UUID(uuidString: $0) })
                        t.transactionState = .deferred
                        return self.tell([t])
                    }
                    _noted("StoreKit's sheet that confirms a purchase isn't shown: what the app buys is bought")
                    let s = Shop.here.sells(good, many: p.quantity, token: p.applicationUsername.flatMap { UUID(uuidString: $0) }, offer: wanted)
                    (t.transactionState, t.transactionIdentifier, t.transactionDate) = (.purchased, "\(s.id)", s.bought)
                } else { (t.transactionState, t.error) = (.failed, SKError(.storeProductNotAvailable)) }
                self.tell([t])
            }
        }
    }
    open func finishTransaction(_ t: SKPaymentTransaction) {
        if let id = t.transactionIdentifier.flatMap({ UInt64($0) }) { Shop.here.change(id) { $0.finished = true } }
        transactions.removeAll { $0 === t }
        DispatchQueue.main.async { self.transactionObservers.forEach { $0.paymentQueue?(self, removedTransactions: [t]) } }
    }
    open func restoreCompletedTransactions() { restoreCompletedTransactions(withApplicationUsername: nil) }
    open func restoreCompletedTransactions(withApplicationUsername: String?) {
        let all = Shop.here.holds.map { s in
            let p = SKMutablePayment(); p.productIdentifier = s.product
            let old = SKPaymentTransaction(p, .purchased), t = SKPaymentTransaction(p, .restored)
            (old.transactionIdentifier, old.transactionDate, t.transactionIdentifier, t.transactionDate, t.original) = ("\(s.original)", s.first, "\(s.id)", s.bought, old)
            return t
        }
        transactions += all
        DispatchQueue.main.async { if !all.isEmpty { self.tell(all) }; self.transactionObservers.forEach { $0.paymentQueueRestoreCompletedTransactionsFinished?(self) } }
    }
    open func presentCodeRedemptionSheet() { unready("the sheet that takes a code") }
}
public final class SKStorefront: NSObject, @unchecked Sendable { public var countryCode: String { Storefront.here.countryCode }; public var identifier: String { Storefront.here.id } }
open class SKStoreReviewController: NSObject {
    @MainActor open class func requestReview() { _noted("StoreKit's sheet that asks for a review isn't shown") }
    @MainActor open class func requestReview(in: UIWindowScene) { _noted("StoreKit's sheet that asks for a review isn't shown") }
}
@_foreign public enum SKProductStorePromotionVisibility: Int, Sendable { case `default`, show, hide }
/// What the App Store shows of the app's goods: the same as `Product.PromotionInfo`.
open class SKProductStorePromotionController: NSObject, @unchecked Sendable {
    private static let one = SKProductStorePromotionController()
    open class func `default`() -> SKProductStorePromotionController { one }
    private func goods(_ ids: [String]) -> [SKProduct] { ids.compactMap { id in Shop.here.goods.first { $0.id == id } }.map { SKProduct($0) } }
    open func storePromotionOrder() async throws -> [SKProduct] { goods(try await Product.PromotionInfo.currentOrder.map(\.productID)) }
    open func update(storePromotionOrder all: [SKProduct]) async throws { try await Product.PromotionInfo.updateProductOrder(byID: all.map(\.productIdentifier)) }
    open func storePromotionVisibility(for p: SKProduct) async throws -> SKProductStorePromotionVisibility { switch Product.PromotionInfo.visibility(of: p.productIdentifier) { case .visible: .show; case .hidden: .hide; default: .default } }
    open func update(storePromotionVisibility v: SKProductStorePromotionVisibility, for p: SKProduct) async throws { try await Product.PromotionInfo.updateProductVisibility(v == .show ? .visible : v == .hide ? .hidden : .appStoreConnectDefault, for: p.productIdentifier) }
    private func tells<T>(_ none: T, _ f: ((T, (any Error)?) -> Void)?, _ get: @escaping () async throws -> T) { Task { @MainActor in do { let v = try await get(); f?(v, nil) } catch { f?(none, error) } } }
    open func fetchStorePromotionOrder(completionHandler f: (([SKProduct], (any Error)?) -> Void)? = nil) { tells([], f) { try await self.storePromotionOrder() } }
    open func update(storePromotionOrder all: [SKProduct], completionHandler f: (((any Error)?) -> Void)?) { tells((), { f?($1) }) { try await self.update(storePromotionOrder: all) } }
    open func fetchStorePromotionVisibility(for p: SKProduct, completionHandler f: ((SKProductStorePromotionVisibility, (any Error)?) -> Void)? = nil) { tells(.default, f) { try await self.storePromotionVisibility(for: p) } }
    open func update(storePromotionVisibility v: SKProductStorePromotionVisibility, for p: SKProduct, completionHandler f: (((any Error)?) -> Void)?) { tells((), { f?($1) }) { try await self.update(storePromotionVisibility: v, for: p) } }
}
