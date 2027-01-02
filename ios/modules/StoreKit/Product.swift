import CryptoKit
@_spi(Modules) import Foundation
@_spi(Modules) @_exported import UIKit

// What is sold: its price, its words, and buying it.

public struct Product: Identifiable, Hashable, @unchecked Sendable {
    public struct ProductType: RawRepresentable, Hashable, Codable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let consumable = Self(rawValue: "Consumable"), nonConsumable = Self(rawValue: "Non-Consumable"), nonRenewable = Self(rawValue: "Non-Renewing Subscription"), autoRenewable = Self(rawValue: "Auto-Renewable Subscription"), subscriptionBundle = Self(rawValue: "Subscription Bundle"), subscriptionSuite = Self(rawValue: "Subscription Suite")
        public var localizedDescription: String { [Self.consumable: "Consumable product", .nonConsumable: "Non-consumable product", .nonRenewable: "Non-renewing subscription", .autoRenewable: "Auto-renewable subscription", .subscriptionBundle: "Subscription bundle", .subscriptionSuite: "Subscription suite"][self] ?? rawValue }
    }
    public let id: String, type: ProductType, displayName: String, description: String, price: Decimal, isFamilyShareable: Bool, subscription: SubscriptionInfo?
    public var priceFormatStyle: Decimal.FormatStyle.Currency { Self.money }
    static var money: Decimal.FormatStyle.Currency { .init(code: "USD", locale: Locale.current) }
    public var subscriptionPeriodFormatStyle: Date.ComponentsFormatStyle { .init(style: .wide, locale: Locale.current) }
    public var subscriptionPeriodUnitFormatStyle: SubscriptionPeriod.Unit.FormatStyle { .init(locale: Locale.current) }
    public var displayPrice: String { price.formatted(priceFormatStyle) }
    public var jsonRepresentation: Data { (try? JSONSerialization.data(withJSONObject: ["id": id, "type": type.rawValue, "attributes": ["name": displayName, "description": ["standard": description]]] as [String: Any])) ?? Data() }
    public static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.price == b.price }
    public func hash(into h: inout Hasher) { h.combine(id) }
    init(_ g: ShopFile.Good, _ group: ShopFile.Group?, _ shop: Shop) {
        let w = Shop.said(g.localizations), cost = Decimal(string: g.displayPrice ?? "0") ?? 0
        (id, displayName, description, price, isFamilyShareable) = (g.productID, w?.displayName ?? g.referenceName ?? "", w?.description ?? "", cost, g.familyShareable ?? false)
        type = switch g.type { case "Consumable": .consumable; case "NonConsumable": .nonConsumable; case "RecurringSubscription": .autoRenewable; default: .nonRenewable }
        subscription = group.flatMap { o in SubscriptionPeriod(g.recurringSubscriptionPeriod ?? "P1M").map { SubscriptionInfo(productID: g.productID, subscriptionGroupID: o.id, groupDisplayName: Shop.said(o.localizations)?.displayName ?? o.name ?? "", groupLevel: g.groupNumber ?? 1, subscriptionPeriod: $0, introductoryOffer: g.introductoryOffer.map { SubscriptionOffer($0, .introductory) }, promotionalOffers: (g.adHocOffers ?? []).map { SubscriptionOffer($0, .promotional) }, winBackOffers: (g.winbackOffers ?? []).map { SubscriptionOffer($0, .winBack) }, price: cost, codes: (g.codeOffers ?? []).map { SubscriptionOffer($0, .init(rawValue: "CodeOffer")) }) } }
    }

    /// Those of the names that are sold; of a name that isn't, nothing is said. Without a file there is no shop and nothing in it.
    public static func products<C: Collection>(for ids: C) async throws -> [Product] where C.Element == String {
        if Shop.here.file == nil { _noted("StoreKit has nothing to sell: the app's scheme names no .storekit file") }
        return ids.compactMap { id in Shop.here.goods.first { $0.id == id } }
    }

    public struct PurchaseOption: Hashable, CustomDebugStringConvertible, @unchecked Sendable {
        let name: String, value: AnyHashable
        /// The offer that it asks for, whatever else it says of that
        var offer: String?
        public var debugDescription: String {
            let said: String? = switch value.base { case let d as Data: d.base64EncodedString(); case let u as UUID: "\"\(u)\""; default: name == "onStorefrontChange" ? nil : "\(value)" }
            return "\"\(name)\"" + (said.map { ": \($0)" } ?? "")
        }
        public static func appAccountToken(_ t: UUID) -> Self { Self(name: "appAccountToken", value: t) }
        public static func quantity(_ n: Int) -> Self { Self(name: "quantity", value: n) }
        public static func simulatesAskToBuyInSandbox(_ b: Bool) -> Self { Self(name: "simulatesAskToBuyInSandbox", value: b) }
        public static func onStorefrontChange(shouldContinuePurchase: @escaping (Storefront) -> Bool) -> Self { Self(name: "onStorefrontChange", value: 0) }
        public static func custom(key: String, value: String) -> Self { Self(name: key, value: value) }
        public static func custom(key: String, value: Double) -> Self { Self(name: key, value: value) }
        public static func custom(key: String, value: Bool) -> Self { Self(name: key, value: value) }
        public static func custom(key: String, value: Data) -> Self { Self(name: key, value: value) }
        private struct Signed: Hashable, CustomStringConvertible {
            let offer: String, by: SubscriptionOffer.Signature
            var description: String {
                "[\"offerID\": \"\(offer)\", \"keyID\": \"\(by.keyID)\", \"signature\": \"PromotionalOfferSignatureMetadata(offerID: \\\"\(offer)\\\", keyID: \\\"\(by.keyID)\\\", nonce: \(by.nonce), signature: \(by.signature), timestamp: \(by.timestamp))\", \"nonce\": \"\(by.nonce)\", \"timestamp\": \(Double(by.timestamp))]"
            }
        }
        public static func promotionalOffer(offerID: String, keyID: String, nonce: UUID, signature: Data, timestamp: Int) -> Self { promotionalOffer(offerID: offerID, signature: .init(keyID: keyID, nonce: nonce, timestamp: timestamp, signature: signature)) }
        public static func promotionalOffer(offerID: String, signature: SubscriptionOffer.Signature) -> Self { Self(name: "promotionalOffer", value: Signed(offer: offerID, by: signature), offer: offerID) }
        public static func promotionalOffer(_ id: String, compactJWS: String) -> [Self] { [Self(name: "adHocOfferId", value: id, offer: id), Self(name: "adHocSignature", value: Data(compactJWS.utf8))] }
        public static func winBackOffer(_ o: SubscriptionOffer) -> Self { Self(name: "offer", value: o.id ?? "", offer: o.id ?? "") }
        public static func introductoryOfferEligibility(compactJWS: String) -> Self { Self(name: "introOfferEligibilityParam", value: compactJWS) }
        public static func seats(_ n: Int) -> Self { Self(name: "finalQuantity", value: Double(n)) }
        public static func multiSeatInvitationSheetSuppressed(_ b: Bool) -> Self { Self(name: "suppressInvitationSheet", value: b) }
        public static func billingPlanType(_ t: SubscriptionInfo.BillingPlanType) -> Self { Self(name: "plan", value: t) }
        // Those of a test's own hands
        public enum SubscriptionRenewalBehavior: Hashable, Codable, Sendable { case cancelImmediately, renewUntilNow }
        public static func purchaseDate(_ d: Date, renewalBehavior: SubscriptionRenewalBehavior = .renewUntilNow) -> Self { Self(name: "date", value: [AnyHashable(d), AnyHashable(renewalBehavior)]) }
        public static func codeOffer(referenceName n: String) -> Self { Self(name: "code", value: n) }
        public static func promotionalOffer(id: String) -> Self { Self(name: "offer", value: id, offer: id) }
    }
    public enum PurchaseResult: Sendable { case success(VerificationResult<Transaction>), userCancelled, pending }
    public enum PurchaseError: LocalizedError, Hashable, Sendable {
        case invalidQuantity, productUnavailable, purchaseNotAllowed, ineligibleForOffer, invalidOfferIdentifier, invalidOfferPrice, invalidOfferSignature, missingOfferParameters, paymentMethodBindingConfigurationRequired
        public var errorDescription: String? { self == .productUnavailable ? "Item Unavailable" : "Unable to Complete Purchase" }
        public var failureReason: String? {
            switch self {
            case .invalidQuantity: "This quantity is invalid."
            case .productUnavailable: "This item is currently unavailable."
            case .purchaseNotAllowed: "Purchases are currently not allowed on this device."
            case .ineligibleForOffer: "You’re not eligible for this offer."
            case .invalidOfferIdentifier, .invalidOfferPrice: "This offer is not available."
            case .invalidOfferSignature: "This offer could not be verified."
            case .missingOfferParameters: "This offer could not be applied."
            case .paymentMethodBindingConfigurationRequired: nil
            }
        }
        public var recoverySuggestion: String? {
            switch self {
            case .invalidQuantity: "Select a different quantity and try again."
            case .productUnavailable: "Contact the developer for more information."
            case .ineligibleForOffer: "Try again without the offer."
            case .invalidOfferIdentifier, .invalidOfferPrice, .invalidOfferSignature, .missingOfferParameters: "Try again without the offer or contact the developer."
            case .purchaseNotAllowed, .paymentMethodBindingConfigurationRequired: nil
            }
        }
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
        func said<T>(_ name: String, _ t: T.Type) -> T? { options.first { $0.name == name }?.value.base as? T }
        let many = said("quantity", Int.self) ?? 1
        guard (1...10).contains(many) else { throw PurchaseError.invalidQuantity }
        if let seats = said("finalQuantity", Double.self), seats > 0 { _noted("StoreKit has no subscriptions with seats here: \(id) is bought for one") }
        var offer: SubscriptionOffer?
        if let w = options.lazy.compactMap(\.offer).first { offer = subscription.flatMap { s in (s.promotionalOffers + s.winBackOffers).first { $0.id == w } }; if offer == nil { throw PurchaseError.invalidOfferIdentifier } }
        else if let w = said("code", String.self) { offer = subscription?.codes.first { $0.id == w }; if offer == nil { throw PurchaseError.invalidOfferIdentifier } }
        else if let s = subscription, await s.isEligibleForIntroOffer { offer = s.introductoryOffer }
        let token = said("appAccountToken", UUID.self), date = said("date", [AnyHashable].self)
        if Shop.here.asks || said("simulatesAskToBuyInSandbox", Bool.self) == true { Shop.here.wish(self, many: many, token: token); return .pending }
        return .success(.verified(Transaction(Shop.here.sells(self, many: many, token: token, offer: offer, at: date?.first?.base as? Date, renews: date?.last?.base as? PurchaseOption.SubscriptionRenewalBehavior != .cancelImmediately))))
    }
    @MainActor @discardableResult public func purchase(confirmIn: some UIScene, options: Set<PurchaseOption> = []) async throws -> PurchaseResult { try await purchase(options: options) }
    @MainActor @discardableResult public func purchase(confirmIn: UIViewController, options: Set<PurchaseOption> = []) async throws -> PurchaseResult { try await purchase(options: options) }
    public var latestTransaction: VerificationResult<Transaction>? { get async { await Transaction.latest(for: id) } }
    public var currentEntitlement: VerificationResult<Transaction>? { get async { await Transaction.currentEntitlement(for: id) } }
    public var currentEntitlements: Transaction.Transactions { Transaction.Transactions(Shop.here.holds.filter { $0.product == id }.map { Transaction($0) }, goesOn: false) }

    public struct SubscriptionPeriod: Hashable, Sendable {
        public enum Unit: Hashable, Comparable, Sendable {
            case day, week, month, year
            var name: String { switch self { case .day: "day"; case .week: "week"; case .month: "month"; case .year: "year" } }
            public var localizedDescription: String { name.capitalized }
            public func formatted() -> String { name.capitalized }
            public func formatted<S: Foundation.FormatStyle>(_ f: S) -> S.FormatOutput where S.FormatInput == Self { f.format(self) }
            /// The name of the unit in the shop's language: that of a time of one, without its number.
            public struct FormatStyle: Foundation.FormatStyle {
                var own: Locale
                init(locale l: Locale) { own = l }
                public func format(_ u: Unit) -> String { SubscriptionPeriod(u, 1).said(in: own).filter { !$0.isNumber }.trimmingCharacters(in: .whitespaces) }
                public func locale(_ l: Locale) -> Self { Self(locale: l) }
            }
        }
        public let unit: Unit, value: Int
        public static let weekly = Self(.week, 1), monthly = Self(.month, 1), yearly = Self(.year, 1), everyThreeDays = Self(.day, 3), everyTwoWeeks = Self(.week, 2), everyTwoMonths = Self(.month, 2), everyThreeMonths = Self(.month, 3), everySixMonths = Self(.month, 6)
        private init(_ u: Unit, _ n: Int) { (unit, value) = (u, n) }
        /// `P1M`, as the file writes it
        init?(_ s: String) { guard s.hasPrefix("P"), let n = Int(s.dropFirst().dropLast()), let u: Unit = switch s.last { case "D": .day; case "W": .week; case "M": .month; case "Y": .year; default: nil } else { return nil }; (unit, value) = n == 7 && u == .day ? (.week, 1) : (u, n) }
        var code: String { "P\(value)" + (switch unit { case .day: "D"; case .week: "W"; case .month: "M"; case .year: "Y" }) }
        func after(_ d: Date) -> Date { Calendar(identifier: .gregorian).date(byAdding: unit == .day ? .day : unit == .week ? .weekOfYear : unit == .month ? .month : .year, value: value, to: d) ?? d }
        fileprivate func said(in l: Locale) -> String {
            switch unit {
            case .day: Duration.seconds(value * 86400).formatted(.units(allowed: [.days], width: .wide).locale(l))
            case .week: Duration.seconds(value * 604_800).formatted(.units(allowed: [.weeks], width: .wide).locale(l))
            default: formatted(Date.ComponentsFormatStyle(style: .wide, locale: l, fields: unit == .month ? [.month] : [.year]), referenceDate: Date(timeIntervalSinceReferenceDate: 0))
            }
        }
        public func formatted() -> String { "\(value) \(unit.name)" + (value == 1 ? "" : "s") }
        public func formatted<S: FormatStyle>(_ f: S, referenceDate d: Date = .now) -> S.FormatOutput where S.FormatInput == Range<Date> { f.format(dateRange(referenceDate: d)) }
        public func formatted<S: FormatStyle>(_ f: S, referenceDate d: Date = .now) -> S.FormatOutput where S.FormatInput == Duration { let r = dateRange(referenceDate: d); return f.format(.seconds(r.upperBound.timeIntervalSince(r.lowerBound))) }
        /// One such time from then on
        public func dateRange(referenceDate d: Date = .now) -> Range<Date> { d..<after(d) }
    }
    public struct SubscriptionOffer: Hashable, @unchecked Sendable {
        public struct OfferType: RawRepresentable, Hashable, Sendable {
            public let rawValue: String
            public init(rawValue: String) { self.rawValue = rawValue }
            public static let introductory = Self(rawValue: "IntroOffer"), promotional = Self(rawValue: "AdhocOffer"), winBack = Self(rawValue: "Winback")
            /// The same, as a transaction says it
            var bought: Transaction.OfferType { [Self.introductory: .introductory, .promotional: .promotional, .winBack: .winBack][self] ?? .code }
            public var localizedDescription: String { self == .introductory || self == .promotional || self == .winBack ? bought.localizedDescription : "" }
        }
        public struct PaymentMode: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let freeTrial = Self(rawValue: "FreeTrial"), payAsYouGo = Self(rawValue: "PayAsYouGo"), payUpFront = Self(rawValue: "PayUpFront"); public var localizedDescription: String { [Self.freeTrial: "Free trial", .payAsYouGo: "Pay as you go", .payUpFront: "Pay up front"][self] ?? "" } }
        public let id: String?, type: OfferType, price: Decimal, period: SubscriptionPeriod, periodCount: Int, paymentMode: PaymentMode
        public var displayPrice: String { price.formatted(Product.money) }
        /// What a server says that an offer may be had: nobody here looks whether it is right.
        public struct Signature: Hashable, Sendable { public var keyID: String, nonce: UUID, timestamp: Int, signature: Data; public init(keyID k: String, nonce n: UUID, timestamp t: Int, signature s: Data) { (keyID, nonce, timestamp, signature) = (k, n, t, s) } }
        init(_ o: ShopFile.Offer, _ t: OfferType) {
            (id, type, price, period, periodCount) = (t == .introductory ? nil : o.offerID ?? o.referenceName, t, Decimal(string: o.displayPrice ?? "0") ?? 0, SubscriptionPeriod(o.subscriptionPeriod ?? "P1M") ?? .monthly, o.numberOfPeriods ?? 1)
            paymentMode = switch o.paymentMode { case "payAsYouGo": .payAsYouGo; case "payUpFront": .payUpFront; default: .freeTrial }
        }
        /// Until when somebody has it who begins now
        func after(_ d: Date) -> Date { (0..<max(1, periodCount)).reduce(d) { d, _ in period.after(d) }
        }
    }
    public struct SubscriptionInfo: Hashable, @unchecked Sendable {
        let productID: String
        public let subscriptionGroupID: String, groupDisplayName: String, groupLevel: Int, subscriptionPeriod: SubscriptionPeriod, introductoryOffer: SubscriptionOffer?, promotionalOffers: [SubscriptionOffer], winBackOffers: [SubscriptionOffer]
        /// What one time of it costs, and what there is for who has a code
        let price: Decimal, codes: [SubscriptionOffer]
        public var isEligibleForIntroOffer: Bool { get async { await Self.isEligibleForIntroOffer(for: subscriptionGroupID) } }
        public static func isEligibleForIntroOffer(for group: String) async -> Bool { !Shop.here.all.contains { $0.group == group } }
        public var status: [Status] { get async throws { try await Self.status(for: subscriptionGroupID) } }
        public static func status(for group: String) async throws -> [Status] { now(group) }
        public static func status(transactionID: UInt64) async throws -> Status? { Shop.here.all.first { $0.id == transactionID }?.group.flatMap { now($0).first } }
        private static func now(_ group: String) -> [Status] { Shop.here.all.last { $0.group == group }.map { [Status(state: $0.revoked != nil ? .revoked : $0.period != nil && ($0.ends() ?? .distantPast) > Date() ? .subscribed : .expired, transaction: .verified(Transaction($0)), renewalInfo: .verified(RenewalInfo($0)))] } ?? [] }
        public struct RenewalState: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let subscribed = Self(rawValue: 1), expired = Self(rawValue: 2), inBillingRetryPeriod = Self(rawValue: 3), inGracePeriod = Self(rawValue: 4), revoked = Self(rawValue: 5); public var localizedDescription: String { ["Currently subscribed", "Subscription expired", "Billing retry period", "Billing grace period", "Access revoked"][max(0, min(4, rawValue - 1))] } }
        public struct Status: Hashable, Sendable {
            public let state: RenewalState, transaction: VerificationResult<Transaction>, renewalInfo: VerificationResult<RenewalInfo>
            public static var updates: Statuses { Statuses() }
            public static var all: AsyncStream<(groupID: String, statuses: [Status])> { AsyncStream { c in for g in Set(Shop.here.all.compactMap(\.group)) { c.yield((g, now(g))) }; c.finish() } }
            public struct Statuses: AsyncSequence, Sendable { public typealias Element = Status; public struct AsyncIterator: AsyncIteratorProtocol { var own: AsyncStream<Status>.AsyncIterator; public mutating func next() async -> Status? { await own.next() } }; public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(own: AsyncStream { c in let id = UUID(); Shop.here.ears[id] = { s in if let g = s.group, let n = now(g).first { c.yield(n) } } }.makeAsyncIterator()) } }
        }
        public struct RenewalInfo: Hashable, @unchecked Sendable {
            public struct ExpirationReason: RawRepresentable, Hashable, Sendable {
                public let rawValue: Int
                public init(rawValue: Int) { self.rawValue = rawValue }
                public static let autoRenewDisabled = Self(rawValue: 1), billingError = Self(rawValue: 2), didNotConsentToPriceIncrease = Self(rawValue: 3), productUnavailable = Self(rawValue: 4), unknown = Self(rawValue: 5), unbundled = Self(rawValue: 6)
                public var localizedDescription: String { [1: "Auto-renew disabled", 2: "Subscription billing error", 3: "Did not consent to subscription price increase", 4: "Subscription not available", 6: "Unbundled"][rawValue] ?? "Unknown" }
            }
            @frozen public enum PriceIncreaseStatus: Hashable, Sendable { case noIncreasePending, pending, agreed; public var localizedDescription: String { switch self { case .noIncreasePending: "No price increase pending"; case .pending: "Price increase pending"; case .agreed: "Price increase accepted" } } }
            public let currentProductID: String, originalTransactionID: UInt64, willAutoRenew: Bool, autoRenewPreference: String?, renewalDate: Date?, recentSubscriptionStartDate: Date, environment: AppStore.Environment, expirationReason: ExpirationReason?, signedDate: Date
            public var isInBillingRetry: Bool { false }
            public var gracePeriodExpirationDate: Date? { nil }
            public var priceIncreaseStatus: PriceIncreaseStatus { .noIncreasePending }
            /// What it will cost next, and in which money
            public var renewalPrice: Decimal? { autoRenewPreference.flatMap { id in Shop.here.goods.first { $0.id == id }?.price } }
            public var currency: Locale.Currency? { renewalPrice == nil ? nil : Locale.Currency("USD") }
            public var offer: Transaction.Offer? { nil }
            public var offerID: String? { nil }
            public var offerType: Transaction.OfferType? { nil }
            public var offerPaymentModeStringRepresentation: String? { nil }
            public var offerPeriodStringRepresentation: String? { nil }
            public var currencyCode: String? { currency?.identifier }
            public var environmentStringRepresentation: String { environment.rawValue }
            /// What may bring back who has left
            public var eligibleWinBackOfferIDs: [String] { willAutoRenew ? [] : Shop.here.goods.first { $0.id == currentProductID }?.subscription?.winBackOffers.compactMap(\.id) ?? [] }
            public let appAccountToken: UUID?
            public var appTransactionID: String { AppTransaction.number }
            public let deviceVerificationNonce = UUID()
            public var deviceVerification: Data { Paper.device(deviceVerificationNonce) }
            // Of bundles, and of who pays a year in months, which a `.storekit` file doesn't have
            public var bundleProductID: String? { nil }
            public var bundleSubscriptionGroupID: String? { nil }
            public var bundleOriginalTransactionID: String? { nil }
            public var willUnbundle: Bool { false }
            public var advancedCommerceInfo: AdvancedCommerceInfo? { nil }
            public var commitmentInfo: CommitmentInfo? { nil }
            public var renewalBillingPlanType: BillingPlanType? { nil }
            public var jsonRepresentation: Data {
                Paper.json(["productId": currentProductID, "originalTransactionId": "\(originalTransactionID)", "autoRenewProductId": autoRenewPreference ?? currentProductID, "autoRenewStatus": willAutoRenew ? 1 : 0, "environment": environment.rawValue, "expirationIntent": expirationReason?.rawValue, "isInBillingRetryPeriod": isInBillingRetry, "priceIncreaseStatus": 0, "recentSubscriptionStartDate": Paper.at(recentSubscriptionStartDate), "renewalDate": renewalDate.map(Paper.at), "renewalPrice": renewalPrice.map(Paper.milli), "currency": currency?.identifier, "eligibleWinBackOfferIds": eligibleWinBackOfferIDs.isEmpty ? nil : eligibleWinBackOfferIDs, "appAccountToken": appAccountToken?.uuidString.lowercased(), "appTransactionId": appTransactionID, "signedDate": Paper.at(signedDate), "deviceVerification": deviceVerification.base64EncodedString(), "deviceVerificationNonce": deviceVerificationNonce.uuidString.lowercased()])
            }
            init(_ s: Sale) { (currentProductID, originalTransactionID, willAutoRenew, autoRenewPreference, renewalDate, recentSubscriptionStartDate, environment, expirationReason, signedDate, appAccountToken) = (s.product, s.original, s.renews, s.renews ? s.product : nil, s.renews ? s.ends() : nil, s.first, .xcode, s.renews ? nil : .autoRenewDisabled, Date(), s.token) }
        }
    }
}

/// Signed by who says it, or not.
public enum VerificationResult<SignedType> {
    public enum VerificationError: LocalizedError, Hashable, Sendable { case revokedCertificate, invalidCertificateChain, invalidDeviceVerification, invalidEncoding, invalidSignature, missingRequiredProperties; public var errorDescription: String? { "The JWS payload could not be verified." } }
    case unverified(SignedType, VerificationError), verified(SignedType)
    public var payloadValue: SignedType { get throws { switch self { case .verified(let v): return v; case .unverified(_, let e): throw e } } }
    public var unsafePayloadValue: SignedType { switch self { case .verified(let v), .unverified(let v, _): v } }
}
/// On a phone each of these papers is signed by Apple. Here it is by a key that is made as the app opens, as Xcode signs them with its own.
protocol Signed { var jsonRepresentation: Data { get }; var signedDate: Date { get }; var deviceVerification: Data { get }; var deviceVerificationNonce: UUID { get } }
extension Transaction: Signed {}
extension AppTransaction: Signed {}
extension Product.SubscriptionInfo.RenewalInfo: Signed {}
extension VerificationResult {
    private var own: any Signed { unsafePayloadValue as! any Signed }
    public var jwsRepresentation: String { Paper.signed(own.jsonRepresentation) }
    private func part(_ i: Int) -> Data { Paper.back(jwsRepresentation.split(separator: ".", omittingEmptySubsequences: false)[i]) }
    public var headerData: Data { part(0) }
    public var payloadData: Data { own.jsonRepresentation }
    /// What the signature is of: the first two parts as they are written
    public var signedData: Data { let s = jwsRepresentation; return Data(s[..<s.lastIndex(of: ".")!].utf8) }
    public var signatureData: Data { part(2) }
    public var signature: P256.Signing.ECDSASignature { try! .init(rawRepresentation: signatureData) }
    public var signedDate: Date { own.signedDate }
    public var deviceVerification: Data { own.deviceVerification }
    public var deviceVerificationNonce: UUID { own.deviceVerificationNonce }
}
enum Paper {
    private static let key = P256.Signing.PrivateKey(), lock = NSLock()
    nonisolated(unsafe) private static var known: [Data: String] = [:]
    /// The same paper keeps its signature.
    static func signed(_ d: Data) -> String {
        lock.withLock {
            if let s = known[d] { return s }
            if known.count > 100 { known = [:] }
            let text = code(json(["alg": "ES256", "kid": "Apple_Xcode_Key", "typ": "JWT"])) + "." + code(d), s = text + "." + code((try! key.signature(for: Data(text.utf8))).rawRepresentation)
            known[d] = s
            return s
        }
    }
    private static func code(_ d: Data) -> String { d.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "") }
    static func back(_ s: Substring) -> Data { let t = s.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/"); return Data(base64Encoded: t + String(repeating: "=", count: (4 - t.count % 4) % 4)) ?? Data() }
    static func json(_ d: [String: Any?]) -> Data { (try? JSONSerialization.data(withJSONObject: d.compactMapValues { $0 }, options: .sortedKeys)) ?? Data() }
    static func at(_ d: Date) -> Int64 { Int64((d.timeIntervalSince1970 * 1000).rounded()) }
    static func milli(_ d: Decimal) -> Int { NSDecimalNumber(decimal: d * 1000).intValue }
    /// What an app compares with what it makes of the same two itself, to see that the paper is for this phone
    static func device(_ nonce: UUID) -> Data { Data(SHA384.hash(data: Data((nonce.uuidString.lowercased() + (AppStore.deviceVerificationID?.uuidString.lowercased() ?? "")).utf8))) }
}
extension VerificationResult: CustomDebugStringConvertible where SignedType: CustomDebugStringConvertible { public var debugDescription: String { unsafePayloadValue.debugDescription } }
// What they say is the paper that was signed.
extension Product: CustomDebugStringConvertible { public var debugDescription: String { String(decoding: jsonRepresentation, as: UTF8.self) } }
extension Transaction: CustomDebugStringConvertible { public var debugDescription: String { String(decoding: jsonRepresentation, as: UTF8.self) } }
extension Product.SubscriptionInfo.RenewalInfo: CustomDebugStringConvertible { public var debugDescription: String { String(decoding: jsonRepresentation, as: UTF8.self) } }
extension Product.SubscriptionPeriod: CustomDebugStringConvertible { public var debugDescription: String { "\(value) \(unit.name.capitalized)\(value == 1 ? "" : "s")" } }
extension Product.SubscriptionPeriod.Unit: CustomDebugStringConvertible { public var debugDescription: String { localizedDescription } }
extension VerificationResult: Equatable where SignedType: Equatable {}
extension VerificationResult: Hashable where SignedType: Hashable {}
extension VerificationResult: Sendable where SignedType: Sendable {}

public struct Transaction: Identifiable, Hashable, @unchecked Sendable {
    public struct OwnershipType: RawRepresentable, Hashable, Codable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let purchased = Self(rawValue: "PURCHASED"), familyShared = Self(rawValue: "FAMILY_SHARED"), assigned = Self(rawValue: "ASSIGNED") }
    public struct RevocationReason: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let developerIssue = Self(rawValue: 1), other = Self(rawValue: 0), upgradedToBundle = Self(rawValue: 2); public var localizedDescription: String { self == .developerIssue ? "Developer issue" : self == .upgradedToBundle ? "Upgraded to bundle" : "Other" } }
    public struct RevocationType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let fullRefund = Self(rawValue: "REFUND_FULL"), proratedRefund = Self(rawValue: "REFUND_PRORATED"), familyRevocation = Self(rawValue: "FAMILY_REVOKE"), assignmentRevocation = Self(rawValue: "ASSIGNMENT_REVOKE") }
    public struct OfferType: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let introductory = Self(rawValue: 1), promotional = Self(rawValue: 2), code = Self(rawValue: 3), winBack = Self(rawValue: 4), retention = Self(rawValue: 5); public var localizedDescription: String { [1: "Introductory offer", 2: "Promotional offer", 3: "Offer code", 4: "Win-back offer", 5: "Retention offer"][rawValue] ?? "" } }
    /// What made it cheaper
    public struct Offer: Hashable, Sendable {
        public struct PaymentMode: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let freeTrial = Self(rawValue: "FREE_TRIAL"), payAsYouGo = Self(rawValue: "PAY_AS_YOU_GO"), payUpFront = Self(rawValue: "PAY_UP_FRONT"), oneTime = Self(rawValue: "ONE_TIME") }
        public let id: String?, type: OfferType, paymentMode: PaymentMode?, period: Product.SubscriptionPeriod?
    }
    public struct Reason: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let purchase = Self(rawValue: "PURCHASE"), renewal = Self(rawValue: "RENEWAL") }
    public enum RefundRequestStatus: Hashable, Sendable { case userCancelled, success }
    public enum RefundRequestError: LocalizedError, Hashable, Sendable {
        case duplicateRequest, failed, ineligible
        public var errorDescription: String? { "Unable to Request Refund" }
        public var failureReason: String? { switch self { case .duplicateRequest: "A refund for this purchase has already been requested."; case .failed: "Something went wrong."; case .ineligible: "This purchase can’t be refunded." } }
        public var recoverySuggestion: String? { self == .failed ? "Try again." : nil }
    }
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
    /// The offer that it was bought with, as long as that is what counts
    public var offer: Offer? { own.deal.flatMap { d in d.until > own.now ? Offer(id: d.id, type: OfferType(rawValue: d.type), paymentMode: .init(rawValue: d.mode), period: Product.SubscriptionPeriod(d.period)) : nil } }
    public var offerType: OfferType? { offer?.type }
    public var offerID: String? { offer?.id }
    public var offerPaymentModeStringRepresentation: String? { offer?.paymentMode?.rawValue }
    public var offerPeriodStringRepresentation: String? { offer?.period?.code }
    public var currencyCode: String? { currency?.identifier }
    public var environmentStringRepresentation: String { environment.rawValue }
    public var reasonStringRepresentation: String { reason.rawValue }
    public var revocationTypeStringRepresentation: String? { revocationType?.rawValue }
    public var appTransactionID: String { AppTransaction.number }
    public var deviceVerificationNonce: UUID { own.nonce ?? UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) }
    public var deviceVerification: Data { Paper.device(deviceVerificationNonce) }
    public var revocationType: RevocationType? { own.revoked == nil ? nil : .fullRefund }
    /// How much of it was given back, of a hundred
    public var revocationPercentage: Decimal? { own.revoked == nil ? nil : 100 }
    public var previousOriginalTransactionID: UInt64? { nil }
    // Of bundles, seats, years that are paid in months and goods that a server names, which a `.storekit` file doesn't have
    public var bundleProductID: String? { nil }
    public var bundleSubscriptionGroupID: String? { nil }
    public var bundleTransactionID: String? { nil }
    public var bundleOriginalTransactionID: String? { nil }
    public var advancedCommerceInfo: AdvancedCommerceInfo? { nil }
    public var billingPlanType: Product.SubscriptionInfo.BillingPlanType? { nil }
    public var commitmentInfo: CommitmentInfo? { nil }
    public var environment: AppStore.Environment { .xcode }
    public var storefront: Storefront { Storefront.here }
    public var storefrontCountryCode: String { Storefront.here.countryCode }
    public var reason: Reason { .purchase }
    public var price: Decimal? { own.deal.flatMap { $0.until > own.now ? Decimal(string: $0.price) : nil } ?? Shop.here.goods.first { $0.id == own.product }?.price }
    public var currency: Locale.Currency? { Locale.Currency("USD") }
    public var jsonRepresentation: Data {
        Paper.json(["transactionId": "\(id)", "originalTransactionId": "\(originalID)", "productId": productID, "bundleId": appBundleID, "type": own.type, "subscriptionGroupIdentifier": subscriptionGroupID, "purchaseDate": Paper.at(purchaseDate), "originalPurchaseDate": Paper.at(originalPurchaseDate), "expiresDate": expirationDate.map(Paper.at), "quantity": purchasedQuantity, "inAppOwnershipType": ownershipType.rawValue, "appAccountToken": appAccountToken?.uuidString.lowercased(), "environment": environment.rawValue, "storefront": storefront.countryCode, "storefrontId": storefront.id, "transactionReason": reason.rawValue, "price": price.map(Paper.milli), "currency": currency?.identifier, "offerType": offer?.type.rawValue, "offerIdentifier": offer?.id, "offerDiscountType": offer?.paymentMode?.rawValue, "offerPeriod": offer?.period?.code, "isUpgraded": isUpgraded ? true : nil, "revocationDate": revocationDate.map(Paper.at), "revocationReason": revocationReason?.rawValue, "appTransactionId": appTransactionID, "signedDate": Paper.at(signedDate), "deviceVerification": deviceVerification.base64EncodedString(), "deviceVerificationNonce": deviceVerificationNonce.uuidString.lowercased()])
    }
    public var subscriptionStatus: Product.SubscriptionInfo.Status? { get async { guard let g = own.group else { return nil }; return try? await Product.SubscriptionInfo.status(for: g).first } }
    public func finish() async { Shop.here.change(own.id) { $0.finished = true } }
    @MainActor public func beginRefundRequest(in: UIWindowScene) async throws -> RefundRequestStatus { unready("the sheet that asks for money back") }
    @MainActor public func beginRefundRequest(in: UIViewController) async throws -> RefundRequestStatus { unready("the sheet that asks for money back") }
    @MainActor public static func beginRefundRequest(for: UInt64, in: UIWindowScene) async throws -> RefundRequestStatus { unready("the sheet that asks for money back") }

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
    case unknown, userCancelled, networkError(URLError), systemError(any Error), notAvailableInStorefront, notEntitled, unsupported, invalidPresentationContext
    public var errorDescription: String? { switch self { case .userCancelled: "Request Canceled"; case .networkError(let e): e.localizedDescription; case .systemError(let e): e.localizedDescription; case .notAvailableInStorefront: "Item Unavailable"; default: "Unable to Complete Request" } }
    public var failureReason: String? { switch self { case .unknown: "Something went wrong."; case .userCancelled: "This request was canceled."; case .notAvailableInStorefront: "This item is unavailable in your country or region."; case .notEntitled: "The app is not entitled to complete this request."; default: nil } }
    public var recoverySuggestion: String? { switch self { case .unknown, .userCancelled: "Try again."; default: nil } }
}
public struct Storefront: Identifiable, Hashable, Sendable {
    public let id: String, countryCode: String
    public var currency: Locale.Currency? { Locale.Currency("USD") }
    static var here: Storefront { Storefront(id: "143441", countryCode: Shop.here.storefront) }
    public static var current: Storefront? { get async { here } }
    /// Nobody moves to another country here.
    public struct Storefronts: AsyncSequence, Sendable { public typealias Element = Storefront; public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Storefront? { try? await Task.sleep(for: .seconds(1_000_000_000)); return nil } }; public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() } }
    public static var updates: Storefronts { Storefronts() }
}
public enum AppStore {
    public struct Environment: RawRepresentable, Hashable, Codable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let production = Self(rawValue: "Production"), sandbox = Self(rawValue: "Sandbox"), xcode = Self(rawValue: "Xcode") }
    public struct Platform: RawRepresentable, Hashable, Codable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let iOS = Self(rawValue: "iOS"), macOS = Self(rawValue: "macOS"), tvOS = Self(rawValue: "tvOS"), visionOS = Self(rawValue: "visionOS"), managed = Self(rawValue: "MANAGED") }
    /// Xcode's own shop has no page of the app, and so no age that it is for.
    public static var ageRatingCode: Int? { get async { nil } }
    public static var canMakePayments: Bool { true }
    public static var deviceVerificationID: UUID? { UUID(uuidString: "00000000-0000-0000-0000-000000000001") }
    public static func sync() async throws {}
    /// The simulator has the sheet with the stars; here nobody is asked.
    @MainActor public static func requestReview(in: UIWindowScene) { _noted("StoreKit's sheet that asks for a review isn't shown") }
    @MainActor public static func requestReview(in: UIViewController) { _noted("StoreKit's sheet that asks for a review isn't shown") }
    @MainActor public static func showManageSubscriptions(in: UIWindowScene) async throws { unready("the sheet with the subscriptions") }
    @MainActor public static func showManageSubscriptions(in: UIWindowScene, subscriptionGroupID: String) async throws { unready("the sheet with the subscriptions") }
    @MainActor public static func presentOfferCodeRedeemSheet(in: UIWindowScene) async throws { unready("the sheet that takes a code") }
    @MainActor public static func presentOfferCodeRedeemSheet(from: UIViewController, options: Set<RedeemOption> = []) async throws -> VerificationResult<Transaction> { unready("the sheet that takes a code") }
    @MainActor public static func presentMerchandising(_ kind: AppStoreMerchandisingKind, from: UIViewController) async throws -> AppStoreMerchandisingKind.PresentationResult { unready("the App Store's sheet with bundles") }
}
/// Where the app itself comes from
public struct AppTransaction: Hashable, CustomDebugStringConvertible, Sendable {
    public struct StoreType: RawRepresentable, Hashable, Codable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let consumer = Self(rawValue: "CONSUMER"), enterprise = Self(rawValue: "ENTERPRISE"), education = Self(rawValue: "EDUCATION") }
    public let appVersion: String, originalAppVersion: String, bundleID: String, originalPurchaseDate: Date, signedDate: Date
    public let deviceVerificationNonce = UUID()
    public var deviceVerification: Data { Paper.device(deviceVerificationNonce) }
    public var environment: AppStore.Environment { .xcode }
    public var appID: UInt64? { 0 }
    public var appVersionID: UInt64? { 0 }
    public var preorderDate: Date? { nil }
    public var revocationDate: Date? { nil }
    public var originalPlatform: AppStore.Platform { .iOS }
    public var storeType: StoreType { .consumer }
    public var originalPlatformStringRepresentation: String { originalPlatform.rawValue }
    public var storeTypeStringRepresentation: String { storeType.rawValue }
    static let number = "704346128300986174"
    public var appTransactionID: String { Self.number }
    public var jsonRepresentation: Data { Paper.json(["receiptType": environment.rawValue, "appAppleId": 0, "bundleId": bundleID, "applicationVersion": appVersion, "versionExternalIdentifier": 0, "originalApplicationVersion": originalAppVersion, "originalPurchaseDate": Paper.at(originalPurchaseDate), "originalPlatform": originalPlatform.rawValue, "appTransactionId": appTransactionID, "receiptCreationDate": Paper.at(signedDate), "requestDate": Paper.at(signedDate), "deviceVerification": deviceVerification.base64EncodedString(), "deviceVerificationNonce": deviceVerificationNonce.uuidString.lowercased()]) }
    public var debugDescription: String { String(decoding: jsonRepresentation, as: UTF8.self) }
    private static let here: AppTransaction = { let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"; return AppTransaction(appVersion: v, originalAppVersion: "1.0", bundleID: Bundle.main.bundleIdentifier ?? "", originalPurchaseDate: Date(timeIntervalSince1970: 1_375_340_400), signedDate: Date()) }()
    public static var shared: VerificationResult<AppTransaction> { get async throws { .verified(here) } }
    public static func refresh() async throws -> VerificationResult<AppTransaction> { try await shared }
    /// Everybody who uses the app on this phone: one
    public struct AppTransactions: AsyncSequence, Sendable { public typealias Element = VerificationResult<AppTransaction>; public struct AsyncIterator: AsyncIteratorProtocol { var all: [Element]; public mutating func next() async -> Element? { all.popLast() } }; public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(all: [.verified(here)]) } }
    public static var all: AppTransactions { AppTransactions() }
}
