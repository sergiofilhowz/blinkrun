@_exported import Contacts
@_exported import Foundation
import UIKit

// Apple Pay. A simulator has four cards of its own and says that it can pay; the sheet that asks for the payment is the system's, and isn't here.

public struct PKPaymentNetwork: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ s: String) { rawValue = s }
    public static let amex = Self("AmEx"), barcode = Self("Barcode"), bancomat = Self("Bancomat"), bancontact = Self("Bancontact"), cartesBancaires = Self("CartesBancaires"), chinaUnionPay = Self("ChinaUnionPay"), dankort = Self("Dankort"), discover = Self("Discover"), eftpos = Self("Eftpos"), electron = Self("Electron"), elo = Self("Elo"), girocard = Self("Girocard"), himyan = Self("Himyan"), idCredit = Self("iD"), interac = Self("Interac"), jaywan = Self("Jaywan"), JCB = Self("JCB"), maestro = Self("Maestro"), mada = Self("Mada"), masterCard = Self("MasterCard"), mir = Self("Mir"), meeza = Self("Meeza"), nanaco = Self("Nanaco"), NAPAS = Self("NAPAS"), pagoBancomat = Self("PagoBancomat"), postFinance = Self("PostFinance"), privateLabel = Self("PrivateLabel"), quicPay = Self("QUICPay"), suica = Self("Suica"), tmoney = Self("T-money"), visa = Self("Visa"), vPay = Self("VPay"), waon = Self("Waon")
}
@_foreign public enum PKPaymentMethodType: UInt, Sendable { case unknown, debit, credit, prepaid, store, eMoney }
@_foreign public enum PKPaymentSummaryItemType: UInt, Sendable { case final, pending }
@_foreign public enum PKShippingType: UInt, Sendable { case shipping, delivery, storePickup, servicePickup }
@_foreign public enum PKShippingContactEditingMode: UInt, Sendable { case available = 1, storePickup; public static var enabled: Self { .available } }
@_foreign public enum PKPaymentAuthorizationStatus: Int, Sendable { case success, failure, invalidBillingPostalAddress, invalidShippingPostalAddress, invalidShippingContact, pinRequired, pinIncorrect, pinLockout }
@_foreign public enum PKApplePayLaterAvailability: Int, Sendable { case available, unavailableItemIneligible, unavailableRecurringTransaction }
public struct PKMerchantCapability: OptionSet, Hashable, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let threeDSecure = Self(rawValue: 1), emv = Self(rawValue: 2), credit = Self(rawValue: 4), debit = Self(rawValue: 8), instantFundsOut = Self(rawValue: 128)
    public static var capability3DS: Self { .threeDSecure }; public static var capabilityEMV: Self { .emv }; public static var capabilityCredit: Self { .credit }; public static var capabilityDebit: Self { .debit }
}
public struct PKAddressField: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let postalAddress = Self(rawValue: 1), phone = Self(rawValue: 2), email = Self(rawValue: 4), name = Self(rawValue: 8), all = Self(rawValue: 15) }
public struct PKContactField: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let postalAddress = Self(rawValue: "post"), emailAddress = Self(rawValue: "email"), phoneNumber = Self(rawValue: "phone"), name = Self(rawValue: "name"), phoneticName = Self(rawValue: "phoneticName")
}

open class PKPaymentSummaryItem: NSObject, @unchecked Sendable {
    open var label: String, amount: NSDecimalNumber, type = PKPaymentSummaryItemType.final
    public override required init() { (label, amount) = ("", .zero); super.init() }
    public convenience init(label: String, amount: NSDecimalNumber) { self.init(); (self.label, self.amount) = (label, amount) }
    public convenience init(label: String, amount: NSDecimalNumber, type: PKPaymentSummaryItemType) { self.init(label: label, amount: amount); self.type = type }
    open override func isEqual(_ o: Any?) -> Bool { guard let o = o as? PKPaymentSummaryItem, Swift.type(of: o) == Swift.type(of: self) else { return false }; return o.label == label && o.amount == amount && o.type == type }
    open override var hash: Int { label.hashValue }
}
open class PKRecurringPaymentSummaryItem: PKPaymentSummaryItem, @unchecked Sendable { open var startDate: Date?, intervalUnit = NSCalendar.Unit.month, intervalCount = 1, endDate: Date? }
open class PKDeferredPaymentSummaryItem: PKPaymentSummaryItem, @unchecked Sendable { open var deferredDate = Date() }
open class PKAutomaticReloadPaymentSummaryItem: PKPaymentSummaryItem, @unchecked Sendable { open var thresholdAmount = NSDecimalNumber.zero }
open class PKDisbursementSummaryItem: PKPaymentSummaryItem, @unchecked Sendable {}
open class PKInstantFundsOutFeeSummaryItem: PKPaymentSummaryItem, @unchecked Sendable {}
open class PKDateComponentsRange: NSObject, @unchecked Sendable { public let startDateComponents: DateComponents, endDateComponents: DateComponents; public init?(start: DateComponents, end: DateComponents) { (startDateComponents, endDateComponents) = (start, end) } }
open class PKShippingMethod: PKPaymentSummaryItem, @unchecked Sendable { open var identifier: String?, detail: String?, dateComponentsRange: PKDateComponentsRange? }
open class PKContact: NSObject, @unchecked Sendable { open var name: PersonNameComponents?, postalAddress: CNPostalAddress?, emailAddress: String?, phoneNumber: CNPhoneNumber?, supplementarySubLocality: String?; public override init() {} }
open class PKPaymentTokenContext: NSObject, @unchecked Sendable { open var merchantIdentifier: String, externalIdentifier: String, merchantName: String, merchantDomain: String?, amount: NSDecimalNumber; public init(merchantIdentifier: String, externalIdentifier: String, merchantName: String, merchantDomain: String?, amount: NSDecimalNumber) { (self.merchantIdentifier, self.externalIdentifier, self.merchantName, self.merchantDomain, self.amount) = (merchantIdentifier, externalIdentifier, merchantName, merchantDomain, amount) } }
open class PKRecurringPaymentRequest: NSObject, @unchecked Sendable {
    open var paymentDescription: String, regularBilling: PKRecurringPaymentSummaryItem, trialBilling: PKRecurringPaymentSummaryItem?, billingAgreement: String?, managementURL: URL, tokenNotificationURL: URL?
    public init(paymentDescription: String, regularBilling: PKRecurringPaymentSummaryItem, managementURL: URL) { (self.paymentDescription, self.regularBilling, self.managementURL) = (paymentDescription, regularBilling, managementURL) }
}
open class PKAutomaticReloadPaymentRequest: NSObject, @unchecked Sendable {
    open var paymentDescription: String, automaticReloadBilling: PKAutomaticReloadPaymentSummaryItem, billingAgreement: String?, managementURL: URL, tokenNotificationURL: URL?
    public init(paymentDescription: String, automaticReloadBilling: PKAutomaticReloadPaymentSummaryItem, managementURL: URL) { (self.paymentDescription, self.automaticReloadBilling, self.managementURL) = (paymentDescription, automaticReloadBilling, managementURL) }
}
open class PKDeferredPaymentRequest: NSObject, @unchecked Sendable {
    open var paymentDescription: String, deferredBilling: PKDeferredPaymentSummaryItem, billingAgreement: String?, managementURL: URL, tokenNotificationURL: URL?, freeCancellationDate: Date?, freeCancellationDateTimeZone: TimeZone?
    public init(paymentDescription: String, deferredBilling: PKDeferredPaymentSummaryItem, managementURL: URL) { (self.paymentDescription, self.deferredBilling, self.managementURL) = (paymentDescription, deferredBilling, managementURL) }
}
open class PKPaymentRequest: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    open class func availableNetworks() -> [PKPaymentNetwork] { [.amex, .bancontact, .cartesBancaires, .chinaUnionPay, .dankort, .discover, .eftpos, .electron, .elo, .girocard, .himyan, .idCredit, .interac, .jaywan, .JCB, .maestro, .mada, .masterCard, .mir, .meeza, .nanaco, .NAPAS, .pagoBancomat, .postFinance, .privateLabel, .quicPay, .suica, .tmoney, .visa, .vPay, .waon] }
    open var merchantIdentifier = "", countryCode = "", supportedNetworks: [PKPaymentNetwork] = [], merchantCapabilities: PKMerchantCapability = [], supportsCouponCode = false, couponCode: String?, shippingContactEditingMode = PKShippingContactEditingMode.available
    open var paymentSummaryItems: [PKPaymentSummaryItem] = [], currencyCode = "", requiredBillingContactFields: Set<PKContactField> = [], billingContact: PKContact?, requiredShippingContactFields: Set<PKContactField> = [], shippingContact: PKContact?
    open var shippingMethods: [PKShippingMethod]?, shippingType = PKShippingType.shipping, applicationData: Data?, supportedCountries: Set<String>?, multiTokenContexts: [PKPaymentTokenContext] = [], applePayLaterAvailability = PKApplePayLaterAvailability.available
    open var recurringPaymentRequest: PKRecurringPaymentRequest?, automaticReloadPaymentRequest: PKAutomaticReloadPaymentRequest?, deferredPaymentRequest: PKDeferredPaymentRequest?
    private class func wrong(_ c: PKPaymentError.Code, _ key: PKPaymentErrorKey, _ value: String, _ said: String?) -> any Error { var i: [String: Any] = [key.rawValue: value]; i[NSLocalizedDescriptionKey] = said; return PKPaymentError(c, userInfo: i) }
    open class func paymentContactInvalidError(withContactField f: PKContactField, localizedDescription d: String?) -> any Error { wrong(.shippingContactInvalidError, .contactFieldUserInfoKey, f.rawValue, d) }
    open class func paymentShippingAddressInvalidError(withKey k: String, localizedDescription d: String?) -> any Error { wrong(.shippingContactInvalidError, .postalAddressUserInfoKey, k, d) }
    open class func paymentBillingAddressInvalidError(withKey k: String, localizedDescription d: String?) -> any Error { wrong(.billingContactInvalidError, .postalAddressUserInfoKey, k, d) }
    open class func paymentShippingAddressUnserviceableError(withLocalizedDescription d: String?) -> any Error { PKPaymentError(.shippingAddressUnserviceableError, userInfo: d.map { [NSLocalizedDescriptionKey: $0] } ?? [:]) }
    open class func paymentCouponCodeInvalidError(localizedDescription d: String?) -> any Error { PKPaymentError(.couponCodeInvalidError, userInfo: d.map { [NSLocalizedDescriptionKey: $0] } ?? [:]) }
    open class func paymentCouponCodeExpiredError(localizedDescription d: String?) -> any Error { PKPaymentError(.couponCodeExpiredError, userInfo: d.map { [NSLocalizedDescriptionKey: $0] } ?? [:]) }
}
open class PKDisbursementRequest: PKPaymentRequest, @unchecked Sendable {
    open var merchantCategoryCode = 0, requiredRecipientContactFields: [PKContactField] = [], recipientContact: PKContact?
    public override init() { super.init() }
    public convenience init(merchantIdentifier: String, currency: String, region: String, supportedNetworks: [PKPaymentNetwork], merchantCapabilities: PKMerchantCapability, summaryItems: [PKPaymentSummaryItem]) { self.init(); (self.merchantIdentifier, currencyCode, countryCode, self.supportedNetworks, self.merchantCapabilities, paymentSummaryItems) = (merchantIdentifier, currency, region, supportedNetworks, merchantCapabilities, summaryItems) }
}
public struct PKPaymentErrorKey: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let contactFieldUserInfoKey = Self(rawValue: "PKPaymentErrorContactField"), postalAddressUserInfoKey = Self(rawValue: "PKPaymentErrorPostalAddress") }
public let PKPaymentErrorDomain = "PKPaymentErrorDomain"
public struct PKPaymentError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { PKPaymentErrorDomain }
    @_foreign("PKPaymentErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = PKPaymentError; case unknownError = -1, shippingContactInvalidError = 1, billingContactInvalidError, shippingAddressUnserviceableError, couponCodeInvalidError, couponCodeExpiredError }
    public static var unknownError: Code { .unknownError }; public static var shippingContactInvalidError: Code { .shippingContactInvalidError }; public static var billingContactInvalidError: Code { .billingContactInvalidError }; public static var shippingAddressUnserviceableError: Code { .shippingAddressUnserviceableError }; public static var couponCodeInvalidError: Code { .couponCodeInvalidError }; public static var couponCodeExpiredError: Code { .couponCodeExpiredError }
}

// What a payment is, once somebody has agreed to it: a test of an app makes its own by a subclass.
open class PKPaymentMethod: NSObject, @unchecked Sendable { open var displayName: String? { nil }; open var network: PKPaymentNetwork? { nil }; open var type: PKPaymentMethodType { .unknown }; open var secureElementPass: PKSecureElementPass? { nil }; open var billingAddress: CNContact? { nil }; public override init() {} }
open class PKPaymentToken: NSObject, @unchecked Sendable { open var paymentMethod: PKPaymentMethod { PKPaymentMethod() }; open var transactionIdentifier: String { "" }; open var paymentData: Data { Data() }; public override init() {} }
open class PKPayment: NSObject, @unchecked Sendable { open var token: PKPaymentToken { PKPaymentToken() }; open var billingContact: PKContact? { nil }; open var shippingContact: PKContact? { nil }; open var shippingMethod: PKShippingMethod? { nil }; public override init() {} }
open class PKPaymentAuthorizationResult: NSObject, @unchecked Sendable { open var status: PKPaymentAuthorizationStatus, errors: [any Error]!, orderDetails: PKPaymentOrderDetails?; public init(status: PKPaymentAuthorizationStatus, errors: [any Error]?) { (self.status, self.errors) = (status, errors ?? []) } }
open class PKPaymentOrderDetails: NSObject, @unchecked Sendable { open var orderTypeIdentifier: String, orderIdentifier: String, webServiceURL: URL, authenticationToken: String; public init(orderTypeIdentifier: String, orderIdentifier: String, webServiceURL: URL, authenticationToken: String) { (self.orderTypeIdentifier, self.orderIdentifier, self.webServiceURL, self.authenticationToken) = (orderTypeIdentifier, orderIdentifier, webServiceURL, authenticationToken) } }
open class PKPaymentRequestUpdate: NSObject, @unchecked Sendable {
    open var status = PKPaymentAuthorizationStatus.success, paymentSummaryItems: [PKPaymentSummaryItem], shippingMethods: [PKShippingMethod] = [], multiTokenContexts: [PKPaymentTokenContext] = [], recurringPaymentRequest: PKRecurringPaymentRequest?, automaticReloadPaymentRequest: PKAutomaticReloadPaymentRequest?, deferredPaymentRequest: PKDeferredPaymentRequest?
    public init(paymentSummaryItems i: [PKPaymentSummaryItem]) { paymentSummaryItems = i }
}
open class PKPaymentRequestShippingContactUpdate: PKPaymentRequestUpdate, @unchecked Sendable { open var errors: [any Error]! = []; public init(errors: [any Error]?, paymentSummaryItems i: [PKPaymentSummaryItem], shippingMethods: [PKShippingMethod]) { super.init(paymentSummaryItems: i); self.errors = errors ?? []; self.shippingMethods = shippingMethods }; public override init(paymentSummaryItems i: [PKPaymentSummaryItem]) { super.init(paymentSummaryItems: i) } }
open class PKPaymentRequestShippingMethodUpdate: PKPaymentRequestUpdate, @unchecked Sendable {}
open class PKPaymentRequestPaymentMethodUpdate: PKPaymentRequestUpdate, @unchecked Sendable { open var errors: [any Error]! = []; public init(errors: [any Error]?, paymentSummaryItems i: [PKPaymentSummaryItem]) { super.init(paymentSummaryItems: i); self.errors = errors ?? [] }; public override init(paymentSummaryItems i: [PKPaymentSummaryItem]) { super.init(paymentSummaryItems: i) } }
open class PKPaymentRequestCouponCodeUpdate: PKPaymentRequestUpdate, @unchecked Sendable { open var errors: [any Error]! = []; public init(errors: [any Error]?, paymentSummaryItems i: [PKPaymentSummaryItem], shippingMethods: [PKShippingMethod]) { super.init(paymentSummaryItems: i); self.errors = errors ?? []; self.shippingMethods = shippingMethods }; public override init(paymentSummaryItems i: [PKPaymentSummaryItem]) { super.init(paymentSummaryItems: i) } }
open class PKPaymentMerchantSession: NSObject, @unchecked Sendable { public let dictionary: [AnyHashable: Any]; public init(dictionary: [AnyHashable: Any]) { self.dictionary = dictionary } }
open class PKPaymentRequestMerchantSessionUpdate: NSObject, @unchecked Sendable { open var status: PKPaymentAuthorizationStatus, session: PKPaymentMerchantSession?; public init(status: PKPaymentAuthorizationStatus, merchantSession: PKPaymentMerchantSession?) { (self.status, session) = (status, merchantSession) } }

/// The cards of a simulator
private let cards: Set<PKPaymentNetwork> = [.amex, .discover, .masterCard, .visa]
private func can(_ n: [PKPaymentNetwork], _ c: PKMerchantCapability) -> Bool { !cards.isDisjoint(with: n) && (c.isDisjoint(with: [.credit, .debit]) || c.contains(.credit) || c.contains(.debit)) }
@MainActor @objc public protocol PKPaymentAuthorizationControllerDelegate: NSObjectProtocol {
    func paymentAuthorizationControllerDidFinish(_ c: PKPaymentAuthorizationController)
    @objc optional func paymentAuthorizationController(_ c: PKPaymentAuthorizationController, didAuthorizePayment p: PKPayment, handler: @escaping (PKPaymentAuthorizationResult) -> Void)
    @objc optional func paymentAuthorizationController(_ c: PKPaymentAuthorizationController, didAuthorizePayment p: PKPayment, completion: @escaping (PKPaymentAuthorizationStatus) -> Void)
    @objc optional func paymentAuthorizationControllerWillAuthorizePayment(_ c: PKPaymentAuthorizationController)
    @objc optional func paymentAuthorizationController(_ c: PKPaymentAuthorizationController, didRequestMerchantSessionUpdate handler: @escaping (PKPaymentRequestMerchantSessionUpdate) -> Void)
    @objc optional func paymentAuthorizationController(_ c: PKPaymentAuthorizationController, didChangeCouponCode code: String, handler: @escaping (PKPaymentRequestCouponCodeUpdate) -> Void)
    @objc optional func paymentAuthorizationController(_ c: PKPaymentAuthorizationController, didSelectShippingMethod m: PKShippingMethod, handler: @escaping (PKPaymentRequestShippingMethodUpdate) -> Void)
    @objc optional func paymentAuthorizationController(_ c: PKPaymentAuthorizationController, didSelectShippingContact k: PKContact, handler: @escaping (PKPaymentRequestShippingContactUpdate) -> Void)
    @objc optional func paymentAuthorizationController(_ c: PKPaymentAuthorizationController, didSelectPaymentMethod m: PKPaymentMethod, handler: @escaping (PKPaymentRequestPaymentMethodUpdate) -> Void)
    @objc optional func presentationWindow(for c: PKPaymentAuthorizationController) -> UIWindow?
}
open class PKPaymentAuthorizationController: NSObject, @unchecked Sendable {
    public let request: PKPaymentRequest
    open weak var delegate: (any PKPaymentAuthorizationControllerDelegate)?
    public init(paymentRequest r: PKPaymentRequest) { request = r }
    public convenience init(disbursementRequest r: PKDisbursementRequest) { self.init(paymentRequest: r) }
    open class func canMakePayments() -> Bool { true }
    open class func canMakePayments(usingNetworks n: [PKPaymentNetwork]) -> Bool { can(n, []) }
    open class func canMakePayments(usingNetworks n: [PKPaymentNetwork], capabilities c: PKMerchantCapability) -> Bool { can(n, c) }
    open class func supportsDisbursements() -> Bool { false }
    open class func supportsDisbursements(using n: [PKPaymentNetwork]) -> Bool { false }
    open class func supportsDisbursements(using n: [PKPaymentNetwork], capabilities c: PKMerchantCapability) -> Bool { false }
    open func present(completion f: ((Bool) -> Void)? = nil) { unready("Apple Pay's sheet") }
    @discardableResult open func present() async -> Bool { unready("Apple Pay's sheet") }
    open func dismiss(completion f: (() -> Void)? = nil) { DispatchQueue.main.async { f?() } }
    open func dismiss() async {}
}
@MainActor @objc public protocol PKPaymentAuthorizationViewControllerDelegate: NSObjectProtocol {
    func paymentAuthorizationViewControllerDidFinish(_ c: PKPaymentAuthorizationViewController)
    @objc optional func paymentAuthorizationViewController(_ c: PKPaymentAuthorizationViewController, didAuthorizePayment p: PKPayment, handler: @escaping (PKPaymentAuthorizationResult) -> Void)
    @objc optional func paymentAuthorizationViewController(_ c: PKPaymentAuthorizationViewController, didAuthorizePayment p: PKPayment, completion: @escaping (PKPaymentAuthorizationStatus) -> Void)
    @objc optional func paymentAuthorizationViewControllerWillAuthorizePayment(_ c: PKPaymentAuthorizationViewController)
    @objc optional func paymentAuthorizationViewController(_ c: PKPaymentAuthorizationViewController, didChangeCouponCode code: String, handler: @escaping (PKPaymentRequestCouponCodeUpdate) -> Void)
    @objc optional func paymentAuthorizationViewController(_ c: PKPaymentAuthorizationViewController, didSelect m: PKShippingMethod, handler: @escaping (PKPaymentRequestShippingMethodUpdate) -> Void)
    @objc optional func paymentAuthorizationViewController(_ c: PKPaymentAuthorizationViewController, didSelectShippingContact k: PKContact, handler: @escaping (PKPaymentRequestShippingContactUpdate) -> Void)
    @objc optional func paymentAuthorizationViewController(_ c: PKPaymentAuthorizationViewController, didSelect m: PKPaymentMethod, handler: @escaping (PKPaymentRequestPaymentMethodUpdate) -> Void)
}
@MainActor open class PKPaymentAuthorizationViewController: UIViewController {
    open weak var delegate: (any PKPaymentAuthorizationViewControllerDelegate)?
    /// Nothing for a request that lacks what has to be there.
    public init?(paymentRequest r: PKPaymentRequest) {
        guard !r.merchantIdentifier.isEmpty, !r.countryCode.isEmpty, !r.currencyCode.isEmpty, !r.supportedNetworks.isEmpty, !r.paymentSummaryItems.isEmpty, !r.merchantCapabilities.isEmpty else { return nil }
        super.init(nibName: nil, bundle: nil)
    }
    public required init?(coder c: NSCoder) { nil }
    open nonisolated class func canMakePayments() -> Bool { true }
    open nonisolated class func canMakePayments(usingNetworks n: [PKPaymentNetwork]) -> Bool { can(n, []) }
    open nonisolated class func canMakePayments(usingNetworks n: [PKPaymentNetwork], capabilities c: PKMerchantCapability) -> Bool { can(n, c) }
    open nonisolated class func supportsDisbursements() -> Bool { false }
    open override func viewDidLoad() { super.viewDidLoad(); unready("Apple Pay's sheet") }
}
