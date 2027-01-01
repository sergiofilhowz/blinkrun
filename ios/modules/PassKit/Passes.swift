import Foundation
import Native
import UIKit

// Tickets and cards that Wallet keeps. A pass is read out of its file; Wallet itself isn't here, so its library stays empty.

public let PKPassKitErrorDomain = "PKPassKitErrorDomain"
public struct PKPassKitError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { PKPassKitErrorDomain }
    @_foreign("PKPassKitErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = PKPassKitError; case unknownError = -1, invalidDataError = 1, unsupportedVersionError, invalidSignature, notEntitledError }
    public static var unknownError: Code { .unknownError }; public static var invalidDataError: Code { .invalidDataError }; public static var unsupportedVersionError: Code { .unsupportedVersionError }; public static var invalidSignature: Code { .invalidSignature }; public static var notEntitledError: Code { .notEntitledError }
}
public struct PKPassType: RawRepresentable, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let barcode = Self(rawValue: 0), secureElement = Self(rawValue: 1), any = Self(rawValue: .max); public static var payment: Self { .secureElement } }
public typealias PKPassLibraryNotificationKey = NSString
public let PKAddedPassesUserInfoKey = "PKAddedPasses", PKReplacementPassesUserInfoKey = "PKReplacementPasses", PKRemovedPassInfosUserInfoKey = "PKRemovedPassInfos", PKPassTypeIdentifierUserInfoKey = "PKPassTypeIdentifier", PKSerialNumberUserInfoKey = "PKSerialNumber"

open class PKObject: NSObject, @unchecked Sendable {}
open class PKPass: PKObject, @unchecked Sendable {
    private let files: [String: Data], says: [String: Any], words: [String: String]
    public override init() { (files, says, words) = ([:], [:], [:]); super.init() }
    /// Its signature is there, but isn't looked at.
    public init(data: Data) throws {
        guard let all = Self.unpack(data), let text = all["pass.json"], let said = try? JSONSerialization.jsonObject(with: text) as? [String: Any], all["manifest.json"] != nil, all["signature"] != nil, said["passTypeIdentifier"] is String, said["serialNumber"] is String else {
            throw PKPassKitError(.invalidDataError, userInfo: [NSLocalizedDescriptionKey: "The pass cannot be read because it isn’t valid."])
        }
        guard (said["formatVersion"] as? Int ?? 1) == 1 else { throw PKPassKitError(.unsupportedVersionError) }
        let spoken = Bundle.main.preferredLocalizations.first ?? "en", own = all["\(spoken).lproj/pass.strings"] ?? all["en.lproj/pass.strings"]
        (files, says, words) = (all, said, own.flatMap { try? PropertyListSerialization.propertyList(from: $0, options: [], format: nil) as? [String: String] } ?? [:])
        super.init()
        _noted("PassKit: the signature of a pass isn't checked")
    }
    /// The files of an archive, by its list at the end.
    private static func unpack(_ data: Data) -> [String: Data]? {
        let b = [UInt8](data)
        func n(_ at: Int, _ size: Int) -> Int { (0..<size).reduce(0) { $0 | Int(b[at + $1]) << (8 * $1) } }
        guard b.count >= 22, let end = (max(0, b.count - 65557)...(b.count - 22)).last(where: { n($0, 4) == 0x0605_4B50 }) else { return nil }
        var all: [String: Data] = [:], at = n(end + 16, 4)
        for _ in 0..<n(end + 10, 2) {
            guard at + 46 <= b.count, n(at, 4) == 0x0201_4B50 else { return nil }
            let way = n(at + 10, 2), packed = n(at + 20, 4), size = n(at + 24, 4), name = n(at + 28, 2), local = n(at + 42, 4)
            guard at + 46 + name <= b.count, local + 30 <= b.count else { return nil }
            let from = local + 30 + n(local + 26, 2) + n(local + 28, 2), title = String(decoding: b[(at + 46)..<(at + 46 + name)], as: UTF8.self)
            guard from + packed <= b.count else { return nil }
            if !title.hasSuffix("/") {
                if way == 0 { all[title] = Data(b[from..<(from + packed)]) }
                else if way == 8, let one = b[from..<(from + packed)].withUnsafeBytes({ _Unpacker("raw").push($0) }), one.count == size { all[title] = Data(one) }
                else { return nil }
            }
            at += 46 + name + n(at + 30, 2) + n(at + 32, 2)
        }
        return all
    }
    private func text(_ key: String) -> String { says[key] as? String ?? "" }
    private func put(_ s: String) -> String { words[s] ?? s }
    private static let kinds = ["boardingPass", "coupon", "eventTicket", "storeCard", "generic"]
    open var passType: PKPassType { .barcode }
    open var secureElementPass: PKSecureElementPass? { nil }
    open var paymentPass: PKPaymentPass? { nil }
    open var serialNumber: String { text("serialNumber") }
    open var passTypeIdentifier: String { text("passTypeIdentifier") }
    open var organizationName: String { put(text("organizationName")) }
    open var localizedDescription: String { put(text("description")) }
    open var localizedName: String { switch Self.kinds.first(where: { says[$0] != nil }) { case "boardingPass": "Boarding Pass"; case "coupon": "Coupon"; case "eventTicket": "Ticket"; case "storeCard": "Card"; default: "Pass" } }
    open var relevantDate: Date? { ISO8601DateFormatter().date(from: text("relevantDate")) }
    open var userInfo: [AnyHashable: Any]? { says["userInfo"] as? [String: Any] }
    open var webServiceURL: URL? { URL(string: text("webServiceURL")) }
    open var authenticationToken: String? { says["authenticationToken"] as? String }
    open var passURL: URL? { says.isEmpty ? nil : URL(string: "shoebox://card/\(passTypeIdentifier)/\(serialNumber)") }
    open var icon: UIImage { for (name, scale) in [("icon@3x.png", 3.0), ("icon@2x.png", 2), ("icon.png", 1)] { if let d = files[name], let i = UIImage(data: d, scale: scale) { return i } }; return UIImage() }
    open var isRemotePass: Bool { false }
    open var deviceName: String { UIDevice.current.name }
    open func localizedValue(forFieldKey k: String) -> Any? {
        for kind in Self.kinds { for (_, list) in says[kind] as? [String: Any] ?? [:] { for field in list as? [[String: Any]] ?? [] where field["key"] as? String == k { return (field["value"] as? String).map(put) ?? field["value"] } } }
        return nil
    }
    open override func isEqual(_ o: Any?) -> Bool { guard let o = o as? PKPass else { return false }; return o.passTypeIdentifier == passTypeIdentifier && o.serialNumber == serialNumber }
    open override var hash: Int { serialNumber.hashValue }
}
open class PKSecureElementPass: PKPass, @unchecked Sendable {
    @_foreign("PKSecureElementPassActivationState") public enum PassActivationState: Int, Sendable { case activated, requiresActivation, activating, suspended, deactivated }
    open var primaryAccountIdentifier: String { "" }
    open var primaryAccountNumberSuffix: String { "" }
    open var deviceAccountIdentifier: String { "" }
    open var deviceAccountNumberSuffix: String { "" }
    open var passActivationState: PassActivationState { .deactivated }
    open var devicePassIdentifier: String? { nil }
    open var pairedTerminalIdentifier: String? { nil }
}
open class PKPaymentPass: PKSecureElementPass, @unchecked Sendable {}
@_foreign public enum PKPassLibraryAddPassesStatus: Int, Sendable { case didAddPasses, shouldReviewPasses, didCancelAddPasses }
@_foreign public enum PKAutomaticPassPresentationSuppressionResult: UInt, Sendable { case notSupported, alreadyPresenting, denied, cancelled, success }
public typealias PKSuppressionRequestToken = UInt
extension Notification.Name { public static let PKPassLibraryDidChange = Self("PKPassLibraryDidChangeNotification"), PKPassLibraryRemotePaymentPassesDidChange = Self("PKPassLibraryRemotePaymentPassesDidChangeNotification") }
open class PKPassLibrary: NSObject, @unchecked Sendable {
    @_foreign("PKPassLibraryAuthorizationStatus") public enum AuthorizationStatus: Int, Sendable { case notDetermined, denied, authorized, restricted }
    @_foreign("PKPassLibraryCapability") public enum Capability: Int, Sendable { case backgroundAddPasses }
    public override init() { super.init() }
    open class func isPassLibraryAvailable() -> Bool { true }
    open class func isPaymentPassActivationAvailable() -> Bool { false }
    open class func requestAutomaticPassPresentationSuppression(responseHandler f: @escaping (PKAutomaticPassPresentationSuppressionResult) -> Void) -> PKSuppressionRequestToken { DispatchQueue.main.async { f(.notSupported) }; return 0 }
    open class func endAutomaticPassPresentationSuppression(withRequestToken t: PKSuppressionRequestToken) {}
    open class func isSuppressingAutomaticPassPresentation() -> Bool { false }
    open var isSecureElementPassActivationAvailable: Bool { false }
    open var remoteSecureElementPasses: [PKSecureElementPass] { [] }
    open func authorizationStatus(for c: Capability) -> AuthorizationStatus { .notDetermined }
    open func requestAuthorization(for c: Capability, completion f: @escaping (AuthorizationStatus) -> Void) { unready("Wallet's question whether an app may add passes") }
    open func requestAuthorization(for c: Capability) async -> AuthorizationStatus { unready("Wallet's question whether an app may add passes") }
    open func passes() -> [PKPass] { [] }
    open func passes(of t: PKPassType) -> [PKPass] { [] }
    open func remotePaymentPasses() -> [PKPaymentPass] { [] }
    open func pass(withPassTypeIdentifier i: String, serialNumber s: String) -> PKPass? { nil }
    open func containsPass(_ p: PKPass) -> Bool { false }
    open func replacePass(with p: PKPass) -> Bool { false }
    open func removePass(_ p: PKPass) {}
    open func addPasses(_ p: [PKPass], withCompletionHandler f: ((PKPassLibraryAddPassesStatus) -> Void)? = nil) { unready("Wallet's sheet that adds passes") }
    open func addPasses(_ p: [PKPass]) async -> PKPassLibraryAddPassesStatus { unready("Wallet's sheet that adds passes") }
    open func canAddPaymentPass(withPrimaryAccountIdentifier i: String) -> Bool { false }
    open func canAddSecureElementPass(primaryAccountIdentifier i: String) -> Bool { false }
    open func openPaymentSetup() { _noted("PassKit: there is no Wallet here to open") }
    open func present(_ p: PKPaymentPass) { _noted("PassKit: there is no Wallet here to open") }
    open func present(_ p: PKSecureElementPass) { _noted("PassKit: there is no Wallet here to open") }
}

// MARK: Sheets

@MainActor @objc public protocol PKAddPassesViewControllerDelegate: NSObjectProtocol { @objc optional func addPassesViewControllerDidFinish(_ c: PKAddPassesViewController) }
@MainActor open class PKAddPassesViewController: UIViewController {
    open class func canAddPasses() -> Bool { true }
    open weak var delegate: (any PKAddPassesViewControllerDelegate)?
    public convenience init?(pass p: PKPass) { self.init(passes: [p]) }
    public init?(passes p: [PKPass]) { guard !p.isEmpty, !p.contains(where: { $0.serialNumber.isEmpty }) else { return nil }; super.init(nibName: nil, bundle: nil) }
    public required init?(coder c: NSCoder) { nil }
    open override func viewDidLoad() { super.viewDidLoad(); unready("Wallet's sheet that adds passes") }
}
public struct PKEncryptionScheme: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let ECC_V2 = Self(rawValue: "EV_ECC_v2"), RSA_V2 = Self(rawValue: "EV_RSA_v2") }
@_foreign public enum PKAddPaymentPassStyle: UInt, Sendable { case payment, access }
open class PKLabeledValue: NSObject, @unchecked Sendable { public let label: String, value: String; public init(label: String, value: String) { (self.label, self.value) = (label, value) } }
open class PKAddPaymentPassRequestConfiguration: NSObject, @unchecked Sendable {
    public let encryptionScheme: PKEncryptionScheme
    open var style = PKAddPaymentPassStyle.payment, cardholderName: String?, primaryAccountSuffix: String?, cardDetails: [PKLabeledValue] = [], localizedDescription: String?, primaryAccountIdentifier: String?, paymentNetwork: PKPaymentNetwork?, productIdentifiers: Set<String> = [], requiresFelicaSecureElement = false
    public init?(encryptionScheme s: PKEncryptionScheme) { guard s == .ECC_V2 || s == .RSA_V2 else { return nil }; encryptionScheme = s }
}
open class PKAddPaymentPassRequest: NSObject, @unchecked Sendable { open var encryptedPassData: Data?, activationData: Data?, ephemeralPublicKey: Data?, wrappedKey: Data?; public override init() {} }
@MainActor @objc public protocol PKAddPaymentPassViewControllerDelegate: NSObjectProtocol {
    func addPaymentPassViewController(_ c: PKAddPaymentPassViewController, generateRequestWithCertificateChain: [Data], nonce: Data, nonceSignature: Data, completionHandler: @escaping (PKAddPaymentPassRequest) -> Void)
    func addPaymentPassViewController(_ c: PKAddPaymentPassViewController, didFinishAdding p: PKPaymentPass?, error: (any Error)?)
}
/// Only for who Apple lets do it, and never in a simulator.
@MainActor open class PKAddPaymentPassViewController: UIViewController {
    open class func canAddPaymentPass() -> Bool { false }
    open weak var delegate: (any PKAddPaymentPassViewControllerDelegate)?
    public init?(requestConfiguration c: PKAddPaymentPassRequestConfiguration, delegate: (any PKAddPaymentPassViewControllerDelegate)?) { nil }
    public required init?(coder c: NSCoder) { nil }
}

// MARK: Buttons

@_foreign public enum PKPaymentButtonStyle: Int, Sendable { case white, whiteOutline, black, automatic }
@_foreign public enum PKPaymentButtonType: Int, Sendable { case plain, buy, setUp, inStore, donate, checkout, book, subscribe, reload, addMoney, topUp, order, rent, support, contribute, tip, `continue` }
@_foreign public enum PKAddPassButtonStyle: Int, Sendable { case black, blackOutline }
/// Words and a sign on black or white. Apple wrote down the least sizes; the rest is ours.
@MainActor private func write(_ l: UILabel, before: String, after: String, sign: String, ink: UIColor, in b: CGRect) {
    let font = UIFont.systemFont(ofSize: min(22, max(11, b.height * 0.43)), weight: .medium), all = NSMutableAttributedString(string: before.isEmpty ? "" : before + " ", attributes: [.font: font, .foregroundColor: ink])
    if let i = UIImage(systemName: sign, withConfiguration: UIImage.SymbolConfiguration(font: font))?.withTintColor(ink) { all.append(NSAttributedString(attachment: NSTextAttachment(image: i))) }
    all.append(NSAttributedString(string: after, attributes: [.font: font, .foregroundColor: ink]))
    l.attributedText = all
    let s = l.sizeThatFits(CGSize(width: 1000, height: b.height)), k = min(1, (b.width - 12) / max(1, s.width))
    l.transform = .identity
    // The capitals are in the middle: the sign makes the line higher above them.
    l.frame = CGRect(x: (b.width - s.width) / 2, y: (b.height + font.capHeight) / 2 - s.height - font.descender, width: s.width, height: s.height)
    l.transform = CGAffineTransform(scaleX: k, y: k)
}
@MainActor @preconcurrency open class PKPaymentButton: UIButton {
    private let kind: PKPaymentButtonType, look: PKPaymentButtonStyle, words = UILabel()
    public init(paymentButtonType t: PKPaymentButtonType, paymentButtonStyle s: PKPaymentButtonStyle) {
        (kind, look) = (t, s)
        super.init(frame: CGRect(x: 0, y: 0, width: t == .plain ? 100 : 140, height: 30))
        layer.cornerRadius = cornerRadius; clipsToBounds = true
        isAccessibilityElement = true; accessibilityTraits = .button
        accessibilityLabel = says.isEmpty ? "Apple Pay" : says + " Apple Pay"
        words.isUserInteractionEnabled = false
        addSubview(words)
    }
    public convenience init(type: PKPaymentButtonType, style: PKPaymentButtonStyle) { self.init(paymentButtonType: type, paymentButtonStyle: style) }
    public required init?(coder: NSCoder) { unready("a button of Apple Pay out of a nib") }
    private var says: String { switch kind { case .plain: ""; case .buy: "Buy with"; case .setUp: "Set up"; case .inStore: "Pay with"; case .donate: "Donate with"; case .checkout: "Check out with"; case .book: "Book with"; case .subscribe: "Subscribe with"; case .reload: "Reload with"; case .addMoney: "Add Money with"; case .topUp: "Top Up with"; case .order: "Order with"; case .rent: "Rent with"; case .support: "Support with"; case .contribute: "Contribute with"; case .tip: "Tip with"; case .continue: "Continue with" } }
    open var cornerRadius: CGFloat = 4 { didSet { layer.cornerRadius = cornerRadius } }
    open override var intrinsicContentSize: CGSize { CGSize(width: kind == .plain ? 100 : 140, height: 30) }
    open override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : 1 } }
    open override func layoutSubviews() {
        super.layoutSubviews()
        let dark = look == .black || look == .automatic && traitCollection.userInterfaceStyle != .dark
        backgroundColor = dark ? .black : .white
        layer.borderWidth = look == .whiteOutline ? 1 : 0; layer.borderColor = UIColor.black.cgColor
        write(words, before: says, after: "Pay", sign: "apple.logo", ink: dark ? .white : .black, in: bounds)
    }
}
@MainActor @preconcurrency open class PKAddPassButton: UIButton {
    private let words = UILabel()
    open var addPassButtonStyle: PKAddPassButtonStyle { didSet { setNeedsLayout() } }
    public init(addPassButtonStyle s: PKAddPassButtonStyle) {
        addPassButtonStyle = s
        super.init(frame: CGRect(x: 0, y: 0, width: 180, height: 48))
        layer.cornerRadius = 8; clipsToBounds = true; backgroundColor = .black
        isAccessibilityElement = true; accessibilityTraits = .button; accessibilityLabel = "Add to Apple Wallet"
        addSubview(words)
    }
    public required init?(coder: NSCoder) { unready("a button of Wallet out of a nib") }
    open override var intrinsicContentSize: CGSize { CGSize(width: 180, height: 48) }
    open override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : 1 } }
    open override func layoutSubviews() {
        super.layoutSubviews()
        layer.borderWidth = addPassButtonStyle == .blackOutline ? 1 : 0; layer.borderColor = UIColor.white.withAlphaComponent(0.6).cgColor
        write(words, before: "", after: "  Add to Apple Wallet", sign: "wallet.pass.fill", ink: .white, in: bounds)
    }
}
