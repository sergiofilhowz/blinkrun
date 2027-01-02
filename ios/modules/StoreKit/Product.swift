import Foundation
@_spi(Modules) @_exported import UIKit

// What is sold: its price, its words, and buying it.

public struct Product: Identifiable, Hashable, @unchecked Sendable {
    public struct ProductType: RawRepresentable, Hashable, Codable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let consumable = Self(rawValue: "Consumable"), nonConsumable = Self(rawValue: "Non-Consumable"), nonRenewable = Self(rawValue: "Non-Renewing Subscription"), autoRenewable = Self(rawValue: "Auto-Renewable Subscription")
        public var localizedDescription: String { rawValue }
    }
    public let id: String, type: ProductType, displayName: String, description: String, price: Decimal, isFamilyShareable: Bool, subscription: SubscriptionInfo?
    public var priceFormatStyle: Decimal.FormatStyle.Currency { Self.money }
    static var money: Decimal.FormatStyle.Currency { .init(code: "USD", locale: Locale.current) }
    public var displayPrice: String { price.formatted(priceFormatStyle) }
    public var jsonRepresentation: Data { (try? JSONSerialization.data(withJSONObject: ["id": id, "type": type.rawValue, "attributes": ["name": displayName, "description": ["standard": description]]] as [String: Any])) ?? Data() }
    public static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.price == b.price }
    public func hash(into h: inout Hasher) { h.combine(id) }
    init(_ g: ShopFile.Good, _ group: ShopFile.Group?, _ shop: Shop) {
        let w = Shop.said(g.localizations)
        (id, displayName, description, price, isFamilyShareable) = (g.productID, w?.displayName ?? g.referenceName ?? "", w?.description ?? "", Decimal(string: g.displayPrice ?? "0") ?? 0, g.familyShareable ?? false)
        type = switch g.type { case "Consumable": .consumable; case "NonConsumable": .nonConsumable; case "RecurringSubscription": .autoRenewable; default: .nonRenewable }
        subscription = group.flatMap { o in SubscriptionPeriod(g.recurringSubscriptionPeriod ?? "P1M").map { SubscriptionInfo(productID: g.productID, subscriptionGroupID: o.id, groupDisplayName: Shop.said(o.localizations)?.displayName ?? o.name ?? "", groupLevel: g.groupNumber ?? 1, subscriptionPeriod: $0, introductoryOffer: g.introductoryOffer.map { SubscriptionOffer($0, .introductory) }, promotionalOffers: (g.adHocOffers ?? []).map { SubscriptionOffer($0, .promotional) }) } }
    }

    /// Those of the names that are sold; of a name that isn't, nothing is said. Without a file there is no shop and nothing in it.
    public static func products<C: Collection>(for ids: C) async throws -> [Product] where C.Element == String {
        if Shop.here.file == nil { _noted("StoreKit has nothing to sell: the app's scheme names no .storekit file") }
        return ids.compactMap { id in Shop.here.goods.first { $0.id == id } }
    }

    public struct PurchaseOption: Hashable, @unchecked Sendable {
        let name: String, value: AnyHashable
        public static func appAccountToken(_ t: UUID) -> Self { Self(name: "token", value: t) }
        public static func quantity(_ n: Int) -> Self { Self(name: "quantity", value: n) }
        public static func simulatesAskToBuyInSandbox(_ b: Bool) -> Self { Self(name: "asks", value: b) }
        public static func onStorefrontChange(shouldContinuePurchase: @escaping (Storefront) -> Bool) -> Self { Self(name: "storefront", value: 0) }
        public static func custom(key: String, value: String) -> Self { Self(name: key, value: value) }
        public static func custom(key: String, value: Double) -> Self { Self(name: key, value: value) }
        public static func custom(key: String, value: Bool) -> Self { Self(name: key, value: value) }
        public static func custom(key: String, value: Data) -> Self { Self(name: key, value: value) }
        public static func promotionalOffer(offerID: String, keyID: String, nonce: UUID, signature: Data, timestamp: Int) -> Self { Self(name: "offer", value: offerID) }
        public static func promotionalOffer(_ id: String, compactJWS: String) -> [Self] { [Self(name: "offer", value: id)] }
        public static func winBackOffer(_ o: SubscriptionOffer) -> Self { Self(name: "offer", value: o.id ?? "") }
    }
    public enum PurchaseResult: Sendable { case success(VerificationResult<Transaction>), userCancelled, pending }
    public enum PurchaseError: LocalizedError, Hashable, Sendable {
        case invalidQuantity, productUnavailable, purchaseNotAllowed, ineligibleForOffer, invalidOfferIdentifier, invalidOfferPrice, invalidOfferSignature, missingOfferParameters
        public var errorDescription: String? { switch self { case .invalidQuantity: "The quantity is invalid"; case .productUnavailable: "Item Unavailable"; case .purchaseNotAllowed: "Purchase Not Allowed"; default: "Unable to Purchase" } }
    }
    /// It is bought at once: the sheet of Apple's that asks once more isn't shown here.
    @discardableResult public func purchase(options: Set<PurchaseOption> = []) async throws -> PurchaseResult {
        if Shop.here.fails {
            switch (Shop.here.failure as? SKError)?.code {
            case .paymentCancelled: return .userCancelled
            case .unknown, nil: throw StoreKitError.unknown
            case .paymentNotAllowed: throw PurchaseError.purchaseNotAllowed
            case .storeProductNotAvailable: throw StoreKitError.notAvailableInStorefront
            default: throw StoreKitError.systemError(Shop.here.failure)
            }
        }
        _noted("StoreKit's sheet that confirms a purchase isn't shown: what the app buys is bought")
        let many = options.first { $0.name == "quantity" }?.value.base as? Int ?? 1
        guard (1...10).contains(many) else { throw PurchaseError.invalidQuantity }
        let token = options.first { $0.name == "token" }?.value.base as? UUID
        if Shop.here.asks || options.contains(where: { $0.name == "asks" && $0.value.base as? Bool == true }) { Shop.here.wish(self, many: many, token: token); return .pending }
        return .success(.verified(Transaction(Shop.here.sells(self, many: many, token: token))))
    }
    @MainActor @discardableResult public func purchase(confirmIn: some UIScene, options: Set<PurchaseOption> = []) async throws -> PurchaseResult { try await purchase(options: options) }
    @MainActor @discardableResult public func purchase(confirmIn: UIViewController, options: Set<PurchaseOption> = []) async throws -> PurchaseResult { try await purchase(options: options) }
    public var latestTransaction: VerificationResult<Transaction>? { get async { await Transaction.latest(for: id) } }
    public var currentEntitlement: VerificationResult<Transaction>? { get async { await Transaction.currentEntitlement(for: id) } }
    public var currentEntitlements: Transaction.Transactions { Transaction.Transactions(Shop.here.holds.filter { $0.product == id }.map { Transaction($0) }, goesOn: false) }

    public struct SubscriptionPeriod: Hashable, Sendable {
        public enum Unit: Hashable, Comparable, Sendable { case day, week, month, year; public var localizedDescription: String { "\(self)" }; public func formatted() -> String { "\(self)".capitalized } }
        public let unit: Unit, value: Int
        public static let weekly = Self(.week, 1), monthly = Self(.month, 1), yearly = Self(.year, 1), everyThreeDays = Self(.day, 3), everyTwoWeeks = Self(.week, 2), everyTwoMonths = Self(.month, 2), everyThreeMonths = Self(.month, 3), everySixMonths = Self(.month, 6)
        private init(_ u: Unit, _ n: Int) { (unit, value) = (u, n) }
        /// `P1M`, as the file writes it
        init?(_ s: String) { guard s.hasPrefix("P"), let n = Int(s.dropFirst().dropLast()), let u: Unit = switch s.last { case "D": .day; case "W": .week; case "M": .month; case "Y": .year; default: nil } else { return nil }; (unit, value) = n == 7 && u == .day ? (.week, 1) : (u, n) }
        var code: String { "P\(value)" + (switch unit { case .day: "D"; case .week: "W"; case .month: "M"; case .year: "Y" }) }
        func after(_ d: Date) -> Date { Calendar(identifier: .gregorian).date(byAdding: unit == .day ? .day : unit == .week ? .weekOfYear : unit == .month ? .month : .year, value: value, to: d) ?? d }
        public func formatted() -> String { "\(value) \(unit)" + (value == 1 ? "" : "s") }
    }
    public struct SubscriptionOffer: Hashable, @unchecked Sendable {
        public struct OfferType: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let introductory = Self(rawValue: 1), promotional = Self(rawValue: 2), winBack = Self(rawValue: 4) }
        public struct PaymentMode: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let freeTrial = Self(rawValue: "FreeTrial"), payAsYouGo = Self(rawValue: "PayAsYouGo"), payUpFront = Self(rawValue: "PayUpFront") }
        public let id: String?, type: OfferType, price: Decimal, period: SubscriptionPeriod, periodCount: Int, paymentMode: PaymentMode
        public var displayPrice: String { price.formatted(Product.money) }
        init(_ o: ShopFile.Offer, _ t: OfferType) {
            (id, type, price, period, periodCount) = (t == .introductory ? nil : o.offerID ?? o.referenceName, t, Decimal(string: o.displayPrice ?? "0") ?? 0, SubscriptionPeriod(o.subscriptionPeriod ?? "P1M") ?? .monthly, o.numberOfPeriods ?? 1)
            paymentMode = switch o.paymentMode { case "payAsYouGo": .payAsYouGo; case "payUpFront": .payUpFront; default: .freeTrial }
        }
    }
    public struct SubscriptionInfo: Hashable, @unchecked Sendable {
        let productID: String
        public let subscriptionGroupID: String, groupDisplayName: String, groupLevel: Int, subscriptionPeriod: SubscriptionPeriod, introductoryOffer: SubscriptionOffer?, promotionalOffers: [SubscriptionOffer]
        public var winBackOffers: [SubscriptionOffer] { [] }
        public var isEligibleForIntroOffer: Bool { get async { await Self.isEligibleForIntroOffer(for: subscriptionGroupID) } }
        public static func isEligibleForIntroOffer(for group: String) async -> Bool { !Shop.here.all.contains { $0.group == group } }
        public var status: [Status] { get async throws { try await Self.status(for: subscriptionGroupID) } }
        public static func status(for group: String) async throws -> [Status] { now(group) }
        public static func status(transactionID: UInt64) async throws -> Status? { Shop.here.all.first { $0.id == transactionID }?.group.flatMap { now($0).first } }
        private static func now(_ group: String) -> [Status] { Shop.here.all.last { $0.group == group }.map { [Status(state: $0.revoked != nil ? .revoked : $0.period != nil && ($0.ends() ?? .distantPast) > Date() ? .subscribed : .expired, transaction: .verified(Transaction($0)), renewalInfo: .verified(RenewalInfo($0)))] } ?? [] }
        public struct RenewalState: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let subscribed = Self(rawValue: 1), expired = Self(rawValue: 2), inBillingRetryPeriod = Self(rawValue: 3), inGracePeriod = Self(rawValue: 4), revoked = Self(rawValue: 5); public var localizedDescription: String { ["Subscribed", "Expired", "In Billing Retry Period", "In Grace Period", "Revoked"][max(0, min(4, rawValue - 1))] } }
        public struct Status: Hashable, Sendable {
            public let state: RenewalState, transaction: VerificationResult<Transaction>, renewalInfo: VerificationResult<RenewalInfo>
            public static var updates: Statuses { Statuses() }
            public static var all: AsyncStream<(groupID: String, statuses: [Status])> { AsyncStream { c in for g in Set(Shop.here.all.compactMap(\.group)) { c.yield((g, now(g))) }; c.finish() } }
            public struct Statuses: AsyncSequence, Sendable { public typealias Element = Status; public struct AsyncIterator: AsyncIteratorProtocol { var own: AsyncStream<Status>.AsyncIterator; public mutating func next() async -> Status? { await own.next() } }; public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(own: AsyncStream { c in let id = UUID(); Shop.here.ears[id] = { s in if let g = s.group, let n = now(g).first { c.yield(n) } } }.makeAsyncIterator()) } }
        }
        public struct RenewalInfo: Hashable, @unchecked Sendable {
            public enum ExpirationReason: Hashable, Sendable { case autoRenewDisabled, billingError, didNotConsentToPriceIncrease, productUnavailable, unknown }
            public let currentProductID: String, originalTransactionID: UInt64, willAutoRenew: Bool, autoRenewPreference: String?, renewalDate: Date?, recentSubscriptionStartDate: Date, environment: AppStore.Environment, expirationReason: ExpirationReason?, signedDate: Date
            public var isInBillingRetry: Bool { false }
            public var gracePeriodExpirationDate: Date? { nil }
            public var jsonRepresentation: Data { Data("{}".utf8) }
            init(_ s: Sale) { (currentProductID, originalTransactionID, willAutoRenew, autoRenewPreference, renewalDate, recentSubscriptionStartDate, environment, expirationReason, signedDate) = (s.product, s.original, s.renews, s.renews ? s.product : nil, s.renews ? s.ends() : nil, s.first, .xcode, s.renews ? nil : .autoRenewDisabled, Date()) }
        }
    }
}

/// Signed by who says it, or not.
public enum VerificationResult<SignedType> {
    public enum VerificationError: LocalizedError, Hashable, Sendable { case revokedCertificate, invalidCertificateChain, invalidDeviceVerification, invalidEncoding, invalidSignature, missingRequiredProperties; public var errorDescription: String? { "The JWS payload could not be verified." } }
    case unverified(SignedType, VerificationError), verified(SignedType)
    public var payloadValue: SignedType { get throws { switch self { case .verified(let v): return v; case .unverified(_, let e): throw e } } }
    public var unsafePayloadValue: SignedType { switch self { case .verified(let v), .unverified(let v, _): v } }
    public var jwsRepresentation: String { "" }
    public var payloadData: Data { Data() }
    public var signedDate: Date { Date() }
    public var deviceVerification: Data { Data() }
    public var deviceVerificationNonce: UUID { UUID() }
}
extension VerificationResult: Equatable where SignedType: Equatable {}
extension VerificationResult: Hashable where SignedType: Hashable {}
extension VerificationResult: Sendable where SignedType: Sendable {}

public struct Transaction: Identifiable, Hashable, @unchecked Sendable {
    public struct OwnershipType: RawRepresentable, Hashable, Codable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let purchased = Self(rawValue: "PURCHASED"), familyShared = Self(rawValue: "FAMILY_SHARED") }
    public struct RevocationReason: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let developerIssue = Self(rawValue: 1), other = Self(rawValue: 0); public var localizedDescription: String { self == .developerIssue ? "Developer issue" : "Other" } }
    public struct Reason: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let purchase = Self(rawValue: "PURCHASE"), renewal = Self(rawValue: "RENEWAL") }
    public enum RefundRequestStatus: Hashable, Sendable { case userCancelled, success }
    public enum RefundRequestError: Error, Hashable, Sendable { case duplicateRequest, failed }
    private let own: Sale
    init(_ s: Sale) { own = s }
    public static func == (a: Self, b: Self) -> Bool { a.own.id == b.own.id && a.own.revoked == b.own.revoked }
    public func hash(into h: inout Hasher) { h.combine(own.id) }
    public var id: UInt64 { own.id }
    public var originalID: UInt64 { own.original }
    public var productID: String { own.product }
    public var productType: Product.ProductType { Product.ProductType(rawValue: own.type) }
    public var subscriptionGroupID: String? { own.group }
    public var purchaseDate: Date { own.bought }
    public var originalPurchaseDate: Date { own.first }
    public var expirationDate: Date? { own.ends() }
    public var purchasedQuantity: Int { own.many }
    public var isUpgraded: Bool { own.group != nil && own.period == nil }
    public var ownershipType: OwnershipType { .purchased }
    public var appAccountToken: UUID? { own.token }
    public var appBundleID: String { Bundle.main.bundleIdentifier ?? "" }
    public var revocationDate: Date? { own.revoked }
    public var revocationReason: RevocationReason? { own.revoked == nil ? nil : .other }
    public var signedDate: Date { own.bought }
    public var webOrderLineItemID: String? { nil }
    public var environment: AppStore.Environment { .xcode }
    public var storefront: Storefront { Storefront.here }
    public var storefrontCountryCode: String { Storefront.here.countryCode }
    public var reason: Reason { .purchase }
    public var price: Decimal? { Shop.here.goods.first { $0.id == own.product }?.price }
    public var currency: Locale.Currency? { Locale.Currency("USD") }
    public var jsonRepresentation: Data { (try? JSONSerialization.data(withJSONObject: ["transactionId": own.id, "productId": own.product, "type": own.type] as [String: Any])) ?? Data() }
    public var debugDescription: String { "Transaction \(own.id) of \(own.product)" }
    public var subscriptionStatus: Product.SubscriptionInfo.Status? { get async { guard let g = own.group else { return nil }; return try? await Product.SubscriptionInfo.status(for: g).first } }
    public func finish() async { Shop.here.change(own.id) { $0.finished = true } }
    @MainActor public func beginRefundRequest(in: UIWindowScene) async throws -> RefundRequestStatus { unready("the sheet that asks for money back") }

    public struct Transactions: AsyncSequence, Sendable {
        public typealias Element = VerificationResult<Transaction>
        private let all: [Transaction], goesOn: Bool
        init(_ a: [Transaction], goesOn: Bool) { (all, self.goesOn) = (a, goesOn) }
        public struct AsyncIterator: AsyncIteratorProtocol { var own: AsyncStream<Element>.AsyncIterator; public mutating func next() async -> Element? { await own.next() } }
        public func makeAsyncIterator() -> AsyncIterator {
            AsyncIterator(own: AsyncStream { c in
                for t in all { c.yield(.verified(t)) }
                if goesOn { let id = UUID(); Shop.here.ears[id] = { c.yield(.verified(Transaction($0))) }; c.onTermination = { _ in Shop.here.ears[id] = nil } } else { c.finish() }
            }.makeAsyncIterator())
        }
    }
    /// What wasn't finished is told again as the app opens; what is bought now comes back from who buys it.
    public static var updates: Transactions { Transactions([], goesOn: true) }
    public static var all: Transactions { Transactions(Shop.here.all.reversed().map { Transaction($0) }, goesOn: false) }
    public static func all(for id: String) -> Transactions { Transactions(Shop.here.all.reversed().filter { $0.product == id }.map { Transaction($0) }, goesOn: false) }
    public static var unfinished: Transactions { Transactions(Shop.here.all.filter { !$0.finished }.map { Transaction($0) }, goesOn: false) }
    public static var currentEntitlements: Transactions { Transactions(Shop.here.holds.map { Transaction($0) }, goesOn: false) }
    public static func currentEntitlements(for id: String) -> Transactions { Transactions(Shop.here.holds.filter { $0.product == id }.map { Transaction($0) }, goesOn: false) }
    public static func currentEntitlement(for id: String) async -> VerificationResult<Transaction>? { Shop.here.holds.last { $0.product == id }.map { .verified(Transaction($0)) } }
    public static func latest(for id: String) async -> VerificationResult<Transaction>? { Shop.here.all.last { $0.product == id }.map { .verified(Transaction($0)) } }
}

public enum StoreKitError: LocalizedError, Sendable {
    case unknown, userCancelled, networkError(URLError), systemError(any Error), notAvailableInStorefront, notEntitled, unsupported
    public var errorDescription: String? { switch self { case .userCancelled: "Request Canceled"; case .networkError: "Network Unavailable"; case .notAvailableInStorefront: "Not Available"; case .notEntitled: "Missing Entitlement"; default: "Unable to Complete Request" } }
}
public struct Storefront: Hashable, Sendable {
    public let id: String, countryCode: String
    public var currency: Locale.Currency? { Locale.Currency("USD") }
    static var here: Storefront { Storefront(id: "143441", countryCode: Shop.here.storefront) }
    public static var current: Storefront? { get async { here } }
    public static var updates: AsyncStream<Storefront> { AsyncStream { _ in } }
}
public enum AppStore {
    public struct Environment: RawRepresentable, Hashable, Codable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let production = Self(rawValue: "Production"), sandbox = Self(rawValue: "Sandbox"), xcode = Self(rawValue: "Xcode") }
    public static var canMakePayments: Bool { true }
    public static var deviceVerificationID: UUID? { UUID(uuidString: "00000000-0000-0000-0000-000000000001") }
    public static func sync() async throws {}
    /// The simulator has the sheet with the stars; here nobody is asked.
    @MainActor public static func requestReview(in: UIWindowScene) { _noted("StoreKit's sheet that asks for a review isn't shown") }
    @MainActor public static func requestReview(in: UIViewController) { _noted("StoreKit's sheet that asks for a review isn't shown") }
    @MainActor public static func showManageSubscriptions(in: UIWindowScene) async throws { unready("the sheet with the subscriptions") }
    @MainActor public static func showManageSubscriptions(in: UIWindowScene, subscriptionGroupID: String) async throws { unready("the sheet with the subscriptions") }
    @MainActor public static func presentOfferCodeRedeemSheet(in: UIWindowScene) async throws { unready("the sheet that takes a code") }
}
public struct AppTransaction: Hashable, Sendable {
    public let appVersion: String, originalAppVersion: String, bundleID: String, originalPurchaseDate: Date, signedDate: Date
    public var environment: AppStore.Environment { .xcode }
    public var appID: UInt64? { 0 }
    public static var shared: VerificationResult<AppTransaction> { get async throws { let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"; return .verified(AppTransaction(appVersion: v, originalAppVersion: "1.0", bundleID: Bundle.main.bundleIdentifier ?? "", originalPurchaseDate: Date(timeIntervalSince1970: 1_375_340_400), signedDate: Date())) } }
    public static func refresh() async throws -> VerificationResult<AppTransaction> { try await shared }
}
public enum ExternalPurchase { public static var canPresent: Bool { get async { false } } }
