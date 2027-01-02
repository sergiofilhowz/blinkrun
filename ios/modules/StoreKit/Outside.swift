@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// What is paid for elsewhere than in the app, or named by the app's own server. A phone without the country, the contract or the account
// that each of these needs has it too, and says no: so does this one.

// MARK: A shop outside

/// Only an app with Apple's leave may have one, and none here has.
public enum ExternalPurchase {
    public enum NoticeResult: Hashable, Sendable { case cancelled, continuedWithExternalPurchaseToken(token: String) }
    public static var canPresent: Bool { get async { false } }
    public static func presentNoticeSheet() async throws -> NoticeResult { throw StoreKitError.notEntitled }
}
public enum ExternalPurchaseLink {
    public static var canOpen: Bool { get async { false } }
    public static var eligibleURLs: [URL]? { get async { nil } }
    public static func open() async throws { throw StoreKitError.notEntitled }
    public static func open(url: URL) async throws { throw StoreKitError.notEntitled }
}
public enum ExternalPurchaseCustomLink {
    public enum NoticeResult: Hashable, Sendable { case cancelled, continued }
    public enum NoticeType: Hashable, Sendable { case browser, withinApp }
    public enum ExternalPurchaseType: Hashable, Sendable { case outOfApp(destinationURL: URL?), withinApp }
    public struct TokenType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let withinApp = Self(rawValue: "WITHIN_APP"), outOfApp = Self(rawValue: "OUT_OF_APP") }
    public struct Token: Hashable, Sendable { public let value: String }
    public static var isEligible: Bool { get async { false } }
    public static func token(for: TokenType) async throws -> Token? { nil }
    public static func token(for: String) async throws -> Token? { nil }
    public static func showNotice(for: ExternalPurchaseType) async throws -> NoticeResult { throw StoreKitError.notEntitled }
    public static func showNotice(type: NoticeType) async throws -> NoticeResult { throw StoreKitError.notEntitled }
}
/// An account that was made elsewhere
public enum ExternalLinkAccount {
    public static var canOpen: Bool { get async { false } }
    public static func open() async throws { throw StoreKitError.notEntitled }
}
public struct PaymentMethodBinding: Identifiable, Hashable, Sendable {
    public enum PaymentMethodBindingError: LocalizedError, Hashable, Sendable { case notEligible, invalidPinningID, failed; public var errorDescription: String? { "Unable to Complete Request" } }
    public let id: String
    public init(id: String) async throws { throw PaymentMethodBindingError.notEligible }
    public func bind() async throws { throw PaymentMethodBindingError.notEligible }
}

// MARK: Bought from the App Store's page

/// Somebody wants to buy one of the goods that the App Store shows. Nobody comes from there.
public struct PurchaseIntent: Identifiable, Hashable, Sendable {
    public let product: Product, offer: Product.SubscriptionOffer?
    public var id: Product.ID { product.id }
    public struct PurchaseIntents: AsyncSequence, Sendable { public typealias Element = PurchaseIntent; public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> PurchaseIntent? { try? await Task.sleep(for: .seconds(1_000_000_000)); return nil } }; public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() } }
    public static var intents: PurchaseIntents { PurchaseIntents() }
}
extension Product {
    /// In which order the App Store shows this phone what the app sells, and what of it. It is kept with the app; there is no page to see it on.
    public struct PromotionInfo: Identifiable, Hashable, Sendable {
        public enum Visibility: Int, Hashable, Codable, Sendable { case appStoreConnectDefault, visible, hidden }
        public let productID: Product.ID
        public var visibility: Visibility
        public var id: Product.ID { productID }
        private static let place = URL(fileURLWithPath: NSHomeDirectory() + "/Library/.promotions")
        private struct Kept: Codable { var order: [String] = [], seen: [String: Visibility] = [:] }
        private static var kept: Kept {
            get { (try? Data(contentsOf: place)).flatMap { try? JSONDecoder().decode(Kept.self, from: $0) } ?? Kept() }
            set { try? JSONEncoder().encode(newValue).write(to: place) }
        }
        private static func check(_ all: [String]) throws { for id in all where !Shop.here.goods.contains(where: { $0.id == id }) { throw Product.PurchaseError.productUnavailable } }
        /// Nothing as long as nobody has put them in another order
        public static var currentOrder: [PromotionInfo] { get async throws { let k = kept; return k.order.map { PromotionInfo(productID: $0, visibility: k.seen[$0] ?? .appStoreConnectDefault) } } }
        public static func updateProductOrder(byID order: some Collection<String>) async throws { let all = Array(order); try check(all); if all.isEmpty { kept = Kept() } else { kept.order = all } }
        public static func updateProductVisibility(_ v: Visibility, for id: Product.ID) async throws { try check([id]); kept.seen[id] = v }
        static func visibility(of id: String) -> Visibility { kept.seen[id] ?? .appStoreConnectDefault }
        public static func updateAll(_ all: some Collection<PromotionInfo>) async throws { try await updateProductOrder(byID: all.map(\.productID)); for p in all { try await p.update() } }
        public func update() async throws { try await Self.updateProductVisibility(visibility, for: productID) }
    }
}
public struct AppStoreMerchandisingKind: Hashable, Sendable {
    let group: String
    public static func subscriptionBundle(_ groupID: String) -> Self { Self(group: groupID) }
    public enum PresentationResult: Sendable { case dismissed, purchaseCompleted(Product.PurchaseResult) }
}
public struct RedeemOption: Hashable, Sendable {
    let name: String, value: String
    public static func appAccountToken(_ t: UUID) -> Self { Self(name: "token", value: t.uuidString) }
}

// MARK: Goods that a server names

/// One of the names that stand for whatever the app's server sells. Only an app with Apple's leave has such, which no `.storekit` file tells of.
public struct AdvancedCommerceProduct: Identifiable, Hashable, CustomDebugStringConvertible, Sendable {
    public var debugDescription: String { "AdvancedCommerceProduct(id: \(id), type: \(type.rawValue))" }
    public typealias ProductType = Product.ProductType
    public typealias PurchaseResult = Product.PurchaseResult
    public struct PurchaseOption: Hashable, CustomDebugStringConvertible, @unchecked Sendable { let name: String; public var debugDescription: String { "PurchaseOption(\(name))" }; public static func onStorefrontChange(shouldContinuePurchase: @escaping (Storefront) -> Bool) -> Self { Self(name: "storefront") } }
    public let id: String, type: ProductType
    public init(id: String) async throws { throw StoreKitError.unsupported }
    @MainActor @discardableResult public func purchase(compactJWS: String, options: Set<PurchaseOption> = []) async throws -> PurchaseResult { throw StoreKitError.unsupported }
    @MainActor @discardableResult public func purchase(compactJWS: String, confirmIn: UIViewController, options: Set<PurchaseOption> = []) async throws -> PurchaseResult { throw StoreKitError.unsupported }
    @MainActor @discardableResult public func purchase(compactJWS: String, confirmIn: some UIScene, options: Set<PurchaseOption> = []) async throws -> PurchaseResult { throw StoreKitError.unsupported }
    public var allTransactions: Transaction.Transactions { Transaction.all(for: id) }
    public var currentEntitlements: Transaction.Transactions { Transaction.currentEntitlements(for: id) }
    public var latestTransaction: VerificationResult<Transaction>? { get async { await Transaction.latest(for: id) } }
}
/// What the App Store finds wrong in what a server has signed
public struct InvalidRequestError: LocalizedError, Hashable, Sendable { public let code: Int64, message: String; public var errorDescription: String? { message } }
extension Transaction {
    public struct AdvancedCommerceInfo: Hashable, Sendable {
        public struct Offer: Hashable, Sendable {
            public struct Reason: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let acquisition = Self(rawValue: "ACQUISITION"), retention = Self(rawValue: "RETENTION"), winBack = Self(rawValue: "WIN_BACK") }
            public let period: SubscriptionPeriod, periodCount: Int, price: Decimal, reason: Reason
        }
        public struct Refund: Hashable, Sendable {
            public struct RefundType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let full = Self(rawValue: "FULL"), proRated = Self(rawValue: "PRORATED"), custom = Self(rawValue: "CUSTOM") }
            public struct Reason: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let legal = Self(rawValue: "LEGAL"), modifyItems = Self(rawValue: "MODIFY_ITEMS_REFUND"), unfulfilled = Self(rawValue: "FULFILLMENT_ISSUE"), unintended = Self(rawValue: "UNINTENDED_PURCHASE"), unsatisfied = Self(rawValue: "UNSATISFIED_WITH_PURCHASE"), other = Self(rawValue: "OTHER") }
            public let amount: Decimal, date: Date, reason: Reason, type: RefundType
        }
        public struct Partner: Hashable, Sendable { public let id: String, name: String? }
        public struct Item: Hashable, Sendable {
            public struct Details: Hashable, Sendable { public let displayName: String, description: String, offer: Offer?, price: Decimal, sku: String, partners: [Partner] }
            public let details: Details, refunds: [Refund]?, revocationDate: Date?
        }
        public let displayName: String?, description: String?, estimatedTax: Decimal, items: [Item], period: SubscriptionPeriod?, requestReferenceID: String, taxCode: String, taxExclusivePrice: Decimal, taxRate: Decimal
    }
    public struct CommitmentInfo: Hashable, Sendable { public let billingPeriodNumber: UInt64, expirationDate: Date, price: Decimal, totalBillingPeriods: UInt64 }
}
extension Product.SubscriptionInfo.RenewalInfo {
    public struct AdvancedCommerceInfo: Hashable, Sendable {
        public struct Item: Hashable, Sendable {
            public typealias Details = Transaction.AdvancedCommerceInfo.Item.Details
            public struct PriceIncreaseInfo: Hashable, Sendable {
                public struct Status: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let accepted = Self(rawValue: "ACCEPTED"), pending = Self(rawValue: "PENDING"), scheduled = Self(rawValue: "SCHEDULED") }
                public let dependentSKUs: [String], price: Decimal, status: Status
            }
            public let details: Details, priceIncreaseInfo: PriceIncreaseInfo?
        }
        public let consistencyToken: String, displayName: String, description: String, items: [Item], period: SubscriptionPeriod, requestReferenceID: String, taxCode: String
    }
    public struct CommitmentInfo: Hashable, Sendable { public let autoRenewPreference: String, renewalBillingPlanType: Product.SubscriptionInfo.BillingPlanType, renewalDate: Date, renewalPrice: Decimal, willAutoRenew: Bool }
}

// MARK: Ways to pay a subscription

public typealias SubscriptionInfo = Product.SubscriptionInfo
public typealias SubscriptionPeriod = Product.SubscriptionPeriod
public typealias SubscriptionStatus = Product.SubscriptionInfo.Status
public typealias SubscriptionRenewalInfo = Product.SubscriptionInfo.RenewalInfo
public typealias SubscriptionRenewalState = Product.SubscriptionInfo.RenewalState
extension Product.SubscriptionInfo {
    public typealias BillingPeriod = SubscriptionPeriod
    public struct BillingPlanType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let upFront = Self(rawValue: "BILLED_UPFRONT"), monthly = Self(rawValue: "MONTHLY") }
    public struct BillingInfo: Hashable, Sendable { public let price: Decimal, displayPrice: String, period: SubscriptionPeriod }
    public struct CommitmentInfo: Hashable, Sendable { public let price: Decimal, displayPrice: String, period: SubscriptionPeriod }
    /// What one pays at a time, and what in all
    public struct PricingTerms: Hashable, Sendable {
        public struct SinglePrice: Hashable, Sendable { public let billingInfo: BillingInfo, commitmentInfo: CommitmentInfo }
        public struct SeatBasedPricing: Hashable, Sendable { public struct PriceTier: Hashable, Sendable { public let minimumSeats: Int, maximumSeats: Int?, billingInfo: BillingInfo }; public let priceTiers: [PriceTier] }
        public enum PricingModel: Hashable, Sendable { case singlePrice(SinglePrice), seatBased(SeatBasedPricing) }
        public let billingPlanType: BillingPlanType, pricingModel: PricingModel, subscriptionOffers: [Product.SubscriptionOffer]
        public var billingPrice: Decimal { if case .singlePrice(let p) = pricingModel { p.billingInfo.price } else { 0 } }
        public var billingDisplayPrice: String { billingPrice.formatted(Product.money) }
        public var billingPeriod: BillingPeriod { if case .singlePrice(let p) = pricingModel { p.billingInfo.period } else { .monthly } }
        public var commitmentInfo: CommitmentInfo { if case .singlePrice(let p) = pricingModel { p.commitmentInfo } else { CommitmentInfo(price: billingPrice, displayPrice: billingDisplayPrice, period: billingPeriod) } }
        public subscript(offers t: Product.SubscriptionOffer.OfferType) -> [Product.SubscriptionOffer] { subscriptionOffers.filter { $0.type == t } }
    }
    /// A file of Xcode's tells of no other way than to pay each time at its beginning.
    public var pricingTerms: [PricingTerms] {
        let text = price.formatted(Product.money)
        return [PricingTerms(billingPlanType: .upFront, pricingModel: .singlePrice(.init(billingInfo: .init(price: price, displayPrice: text, period: subscriptionPeriod), commitmentInfo: .init(price: price, displayPrice: text, period: subscriptionPeriod))), subscriptionOffers: (introductoryOffer.map { [$0] } ?? []) + promotionalOffers + winBackOffers)]
    }
    public struct BundledSubscription: Identifiable, Hashable, Sendable { public let id: String, displayName: String, description: String, price: Decimal, displayPrice: String, subscriptionGroupID: String, subscriptionGroupDisplayName: String, subscriptionGroupLevel: Int, isFamilyShareable: Bool }
    public var bundledSubscriptions: [BundledSubscription] { [] }
}
